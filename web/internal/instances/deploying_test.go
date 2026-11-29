package instances

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

// An instance is being deployed from the marker adt.sh leaves until its start ends; an old marker (a deployment that was
// never started) and no marker are not.
func TestDeploying(t *testing.T) {
	dir := t.TempDir()
	now := time.Now()
	m := filepath.Join(dir, "plf-1")
	if deploying(m, now) {
		t.Fatal("no marker: not deploying")
	}
	if err := os.WriteFile(m, []byte("1"), 0o644); err != nil {
		t.Fatal(err)
	}
	if !deploying(m, now) {
		t.Fatal("fresh marker: deploying")
	}
	if deploying(m, now.Add(deployingMax+time.Minute)) {
		t.Fatal("old marker: not deploying")
	}
}
