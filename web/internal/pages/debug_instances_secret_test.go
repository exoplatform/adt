package pages

import (
	"fmt"
	"strings"
	"testing"
)

func TestDescriptorArrayMasksEverySecretKey(t *testing.T) {
	d := map[string]any{"DEPLOYMENT_LDAP_ADMIN_PWD": "s3cret-pwd", "DEPLOYMENT_OPTS": "-Dsecret=s3cret-opts", "INSTANCE_KEY": "plf-7.3"}
	out := fmt.Sprintf("%v", descriptorArray("", d))
	if strings.Contains(out, "s3cret") {
		t.Errorf("secret shown in clear: %s", out)
	}
	if !strings.Contains(out, "plf-7.3") {
		t.Errorf("INSTANCE_KEY hidden: %s", out)
	}
}
