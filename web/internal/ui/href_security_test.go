package ui

import (
	"strings"
	"testing"

	"github.com/exoplatform/adt/web/internal/instances"
)

// The browser decodes HTML entities in an attribute before reading the scheme.
func TestHrefTargetRefusesEntityEncodedScriptURLs(t *testing.T) {
	for _, s := range []string{"javascript:alert(1)", "javascript&colon;alert(1)", "&#106;avascript:alert(1)", "java&Tab;script:alert(1)", "data&#58;text/html,x"} {
		if got := hrefTarget(s); got != "#" {
			t.Errorf("hrefTarget(%q) = %q, want #", s, got)
		}
	}
	for _, s := range []string{"https://ci.example.org/job/x?a=1&b=2", "/logs/x.log"} {
		if got := hrefTarget(s); got != s {
			t.Errorf("hrefTarget(%q) = %q, want it unchanged", s, got)
		}
	}
}

func TestRestartLinkRefusesScriptURL(t *testing.T) {
	d := instances.Instance{"DEPLOYMENT_BUILD_URL": "javascript:alert(1)//"}
	if got := BuildRestartLink(d, "https://ci.example.org"); strings.Contains(got, "javascript:") {
		t.Errorf("BuildRestartLink = %s", got)
	}
}
