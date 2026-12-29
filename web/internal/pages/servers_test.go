package pages

import (
	"strings"
	"testing"

	"github.com/exoplatform/adt/web/internal/instances"
)

func TestServersRowLinks(t *testing.T) {
	d := instances.Instance{
		"PRODUCT_NAME":                    "plf",
		"DEPLOYMENT_URL":                  "http://demo.example.org",
		"DEPLOYMENT_APACHE_HTTPS_ENABLED": "true",
		"DEPLOYMENT_BUILD_URL":            "https://ci.example.org/job/demo",
	}
	row := srvRow(nil, d, "acc", srvHostMeta{})
	if !strings.Contains(row.Label, `href="https://demo.example.org"`) {
		t.Errorf("instance link missing: %q", row.Label)
	}
	html := tpl.Must("servers.tmpl", map[string]any{"Cards": []srvCard{}, "SelUp": "", "SelDown": "", "SelDeploying": "", "Hosts": []srvFilterHost{}, "DBs": []string{}, "Groups": []srvGroup{{Rows: []srvRowData{row}}}})
	for _, want := range []string{`href="https://demo.example.org"`, `href="https://ci.example.org/job/demo"`} {
		if !strings.Contains(html, want) {
			t.Errorf("page misses %s", want)
		}
	}
	delete(d, "DEPLOYMENT_URL")
	if got := srvRow(nil, d, "acc", srvHostMeta{}).Label; strings.Contains(got, "<a ") {
		t.Errorf("link without a URL: %q", got)
	}
}
