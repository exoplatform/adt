// Package app wires the process: configuration, shared services and the route table.
//
// Pages register themselves from init() with Handle, so porting a page means adding one file; no shared
// file needs editing and parallel work does not conflict.
package app

import (
	"context"
	"io/fs"
	"net"
	"net/http"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"github.com/exoplatform/adt/web/internal/auth"
	"github.com/exoplatform/adt/web/internal/config"
	"github.com/exoplatform/adt/web/internal/events"
	"github.com/exoplatform/adt/web/internal/instances"
	"github.com/exoplatform/adt/web/internal/push"
	"github.com/exoplatform/adt/web/internal/sessions"
	"github.com/exoplatform/adt/web/static"
)

// App is what every handler gets: the configuration and the shared services.
type App struct {
	Cfg       config.Config
	Instances *instances.Store
	// Events carries the "instance deployed" notifications (see package events).
	Events *events.Service
	// Push sends the Web Push notifications of the deployments to the browsers that follow an instance.
	Push *push.Service
}

type route struct {
	pattern string
	build   func(*App) http.Handler
}

var routes []route

// Handle registers a handler for a ServeMux pattern ("GET /qa", "/rest/local-instances"...).
// build is called once at startup with the App, so handlers can close over its services.
// Call it from init() in the page's file.
func Handle(pattern string, build func(*App) http.Handler) {
	routes = append(routes, route{pattern, build})
}

// HandleFunc is Handle for a plain handler func taking the App.
func HandleFunc(pattern string, f func(*App, http.ResponseWriter, *http.Request)) {
	Handle(pattern, func(a *App) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { f(a, w, r) })
	})
}

// New builds the App.
func New(cfg config.Config) *App {
	dir := ""
	if cfg.DataDir != "" {
		dir = filepath.Join(cfg.DataDir, "conf", "push")
	}
	p := push.Open(dir)
	if cfg.DataDir != "" {
		p.Revoked = sessions.For(cfg.DataDir).IsRevokedID
	}
	p.Subject = config.PrimaryFrontEnd
	if cfg.AcceptanceHost != "" {
		p.Subject = "https://" + cfg.AcceptanceHost
	}
	return &App{Cfg: cfg, Instances: instances.NewStore(cfg), Events: events.NewService(), Push: p}
}

// StartPush sends a Web Push notification for each deployment, on every server (relayed ones included), until ctx ends.
func (a *App) StartPush(ctx context.Context) { go a.Push.Run(ctx, a.Events.All) }

// StartEventRelays follows, until ctx ends, the deployment events of every other acceptance server, so that the
// pages served here hear about the deployments done there. A server that is down is retried in the background.
//
// Every event, from here or from another server, also drops the cached lists of instances: what the pages (and the
// other servers, which read /rest/local-instances) show is then the deployment that just happened, not the
// copy cached before it. The same happens whenever a relay (re)connects, since the events sent while it was down
// are lost.
func (a *App) StartEventRelays(ctx context.Context) {
	all, unsubscribe := a.Events.All.Subscribe()
	go func() {
		defer unsubscribe()
		for {
			select {
			case <-ctx.Done():
				return
			case e := <-all:
				if e.Kind != events.KindBranches { // a deployment or its start: not the refresh of the branches, which has nothing to do with the instances
					a.Instances.InvalidateInstances()
				}
			}
		}
	}()
	// No overall timeout: the streams stay open. Only the connection and the first answer are bounded.
	client := &http.Client{Transport: &http.Transport{
		Proxy:                 http.ProxyFromEnvironment,
		DialContext:           (&net.Dialer{Timeout: 10 * time.Second, KeepAlive: 30 * time.Second}).DialContext,
		TLSHandshakeTimeout:   10 * time.Second,
		ResponseHeaderTimeout: 15 * time.Second,
	}}
	for _, server := range a.Cfg.Servers {
		if events.IsSelf(server, a.Cfg.AcceptanceHost) {
			continue
		}
		go events.Relay(ctx, client, server, a.Events.All, a.Instances.InvalidateInstances)
	}
}

// rootIcons are the files browsers request at the root of the site on their own (the pages of the dashboard link
// /images/..., but a JSON answer, a raw log or a directory listing does not): the same icons, under those names.
var rootIcons = map[string]string{
	"favicon.ico":                      "images/favicon.ico",
	"apple-touch-icon.png":             "images/apple-touch-icon.png",
	"apple-touch-icon-precomposed.png": "images/apple-touch-icon.png",
}

// Handler returns the HTTP handler: identity middleware, registered pages, then static files.
func (a *App) Handler() http.Handler {
	mux := http.NewServeMux()
	sort.SliceStable(routes, func(i, j int) bool { return routes[i].pattern < routes[j].pattern })
	for _, rt := range routes {
		mux.Handle(rt.pattern, rt.build(a))
	}
	var files fs.FS = static.FS
	if a.Cfg.StaticDir != "" {
		files = osFS(a.Cfg.StaticDir)
	}
	fileServer := http.FileServerFS(files)
	// Registered for every method ("/" and not "GET /"): the mux rejects, at startup, a method-less page
	// pattern such as "/server-stats" next to a "GET /" fallback as conflicting. This way a page may register
	// with or without a method.
	// Liveness for monitoring, reached on the socket directly (Apache protects every public path):
	//   curl --unix-socket /run/adt-web/adt-web.sock http://localhost/healthz
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "text/plain; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")
		_, _ = w.Write([]byte("ok\n"))
	})
	mux.Handle("/", http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Unknown paths get the static 404 page; directories are never listed.
		p := strings.TrimPrefix(r.URL.Path, "/")
		if to, ok := rootIcons[p]; ok { // browsers ask for these at the root of any page that does not link its icons
			p = to
			r = r.Clone(r.Context())
			r.URL.Path = "/" + to
		}
		isFile := false
		if f, err := files.Open(p); err == nil {
			if st, err := f.Stat(); err == nil && !st.IsDir() {
				isFile = true
			}
			_ = f.Close()
		}
		if (r.Method != http.MethodGet && r.Method != http.MethodHead) || !isFile || p == "" {
			w.Header().Set("Content-Type", "text/html; charset=utf-8")
			b, _ := fs.ReadFile(files, "errors/404.html")
			a.StaticPageCSP(w, b)
			w.WriteHeader(http.StatusNotFound)
			_, _ = w.Write(b)
			return
		}
		w.Header().Del("Pragma")
		w.Header().Set("Cache-Control", staticCacheControl(p))
		if ct := staticContentType(p); ct != "" {
			w.Header().Set("Content-Type", ct)
		}
		fileServer.ServeHTTP(w, r)
	}))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		id := auth.FromHeaders(r)
		if a.Cfg.DevMode && id.User == "" {
			id = auth.Identity{User: a.Cfg.DevUser, Name: a.Cfg.DevName, Mail: a.Cfg.DevMail}
		}
		// Dynamic pages are never cached; the static file
		// handler above replaces this with the lifetimes of staticCacheControl.
		h := w.Header()
		h.Set("Cache-Control", dynamicCacheControl)
		h.Set("Pragma", "no-cache")
		mux.ServeHTTP(&cspWriter{ResponseWriter: w, a: a}, auth.With(r, id))
	})
}
