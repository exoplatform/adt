package pages

import (
	"net/http/httptest"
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
