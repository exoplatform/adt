package ui

import (
	"strings"
	"testing"

	"github.com/exoplatform/adt/web/internal/instances"
)

func TestJobButton(t *testing.T) {
	if got := JobButton(instances.Instance{}); got != "" {
		t.Errorf("no build URL: got %q", got)
	}
	got := JobButton(instances.Instance{"DEPLOYMENT_BUILD_URL": "https://ci.example.org/job/x"})
	if !strings.Contains(got, `href="https://ci.example.org/job/x"`) {
		t.Errorf("job link missing: %q", got)
	}
	if got := JobButton(instances.Instance{"DEPLOYMENT_BUILD_URL": "javascript:alert(1)"}); strings.Contains(got, "javascript:") {
		t.Errorf("unsafe scheme kept: %q", got)
	}
}
