package pages

import (
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/exoplatform/adt/web/internal/app"
	"github.com/exoplatform/adt/web/internal/config"
)

// Apache sends a visitor to /login?next=... only when it refused the request: no session, or a session it no longer
// accepts (the LDAP password changed, the group was lost). The session cookie still names a user then, so redirecting
// to next would loop forever (ERR_TOO_MANY_REDIRECTS): the form must be shown instead.
func TestLoginWithStaleSessionAndNextShowsTheForm(t *testing.T) {
	a := app.New(config.Config{DataDir: t.TempDir()})
	r := httptest.NewRequest("GET", "/login?next=%2Fservers%3F", nil)
	r.Header.Set("X-Session-User", "alice")
	r.Header.Set("X-Session-Hash", "0123456789abcdef0123456789abcdef01234567")
	w := httptest.NewRecorder()
	a.Handler().ServeHTTP(w, r)
	if w.Code != 200 {
		t.Fatalf("/login?next with a session: %d (Location %q), want the form", w.Code, w.Header().Get("Location"))
	}
}

// Opening /login by hand while signed in still goes to the dashboard.
func TestLoginSignedInWithoutNextRedirects(t *testing.T) {
	a := app.New(config.Config{DataDir: t.TempDir()})
	r := httptest.NewRequest("GET", "/login", nil)
	r.Header.Set("X-Session-User", "alice")
	r.Header.Set("X-Session-Hash", "0123456789abcdef0123456789abcdef01234567")
	w := httptest.NewRecorder()
	a.Handler().ServeHTTP(w, r)
	if w.Code != 302 || w.Header().Get("Location") != "/" {
		t.Fatalf("/login signed in: %d %q", w.Code, w.Header().Get("Location"))
	}
}

// A failed attempt comes back to /login with the login form as Referer: the form again, never a redirect.
func TestLoginAfterFailedAttemptWithStaleSessionShowsTheForm(t *testing.T) {
	a := app.New(config.Config{DataDir: t.TempDir()})
	r := httptest.NewRequest("GET", "http://adt.example/login", nil)
	r.Header.Set("Referer", "http://adt.example/login?next=%2F")
	r.Header.Set("X-Session-User", "alice")
	r.Header.Set("X-Session-Hash", "0123456789abcdef0123456789abcdef01234567")
	w := httptest.NewRecorder()
	a.Handler().ServeHTTP(w, r)
	if w.Code != 200 {
		t.Fatalf("failed attempt: %d %q", w.Code, w.Header().Get("Location"))
	}
}

// A cookie Apache cannot decrypt (the passphrase changed) or no longer accepts: /login has no session user, so it
// expires the cookie in the browser instead of leaving it to be rejected (and logged) on every request.
func TestLoginExpiresACookieApacheCouldNotRead(t *testing.T) {
	a := app.New(config.Config{DataDir: t.TempDir()})
	r := httptest.NewRequest("GET", "/login", nil)
	r.Header.Set("Cookie", "theme=dark; adt_session=garbage%2Bvalue")
	w := httptest.NewRecorder()
	a.Handler().ServeHTTP(w, r)
	if w.Code != 200 {
		t.Fatalf("/login with an unreadable cookie: %d, want the form", w.Code)
	}
	var got string
	for _, c := range w.Result().Header.Values("Set-Cookie") {
		if strings.HasPrefix(c, "adt_session=") {
			got = c
		}
	}
	want := "adt_session=; Path=/; Max-Age=0; HttpOnly; Secure; SameSite=Lax"
	if got != want {
		t.Fatalf("Set-Cookie = %q, want %q", got, want)
	}
}

// Nothing to clear without the cookie, and a valid session is never ended by a visit to /login (a cross-site link
// must not be able to sign somebody out).
func TestLoginKeepsAValidSessionAndSetsNoCookieWithoutOne(t *testing.T) {
	a := app.New(config.Config{DataDir: t.TempDir()})
	for name, hdr := range map[string]map[string]string{
		"no cookie":     {},
		"valid session": {"Cookie": "adt_session=abc", "X-Session-User": "alice"},
	} {
		r := httptest.NewRequest("GET", "/login?next=%2F", nil)
		for k, v := range hdr {
			r.Header.Set(k, v)
		}
		w := httptest.NewRecorder()
		a.Handler().ServeHTTP(w, r)
		if c := w.Result().Header.Values("Set-Cookie"); len(c) != 0 {
			t.Errorf("%s: Set-Cookie %q, want none", name, c)
		}
	}
}
