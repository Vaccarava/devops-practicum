terraform {
  required_version = ">= 1.5.0"
}

locals {
  dir = "${path.module}/../Ansible"
  inventory = <<-INI
    [proxy_servers]
    proxy ansible_host=10.88.0.23

    [web_servers]
    web1 ansible_host=10.88.16.76
    web2 ansible_host=10.88.0.79

    [all:vars]
    ansible_user=ubuntu
    ansible_ssh_private_key_file=/home/ubuntu/.ssh/id_ed25519
    ansible_python_interpreter=/usr/bin/python3
  INI
}

resource "terraform_data" "ansible" {
  triggers_replace = {
    manifest = filesha256("${path.module}/main.tf")
    files = { for f in fileset(local.dir, "**") :
      f => filesha256("${local.dir}/${f}")
      if startswith(f, "roles/") || contains(["playbook.yml", "ansible.cfg"], f)
    }
  }

  provisioner "local-exec" {
    working_dir = local.dir
    environment = { INVENTORY = local.inventory }
    command     = <<-SH
      set -eu
      printf '%s' "$INVENTORY" > inventory.terraform.ini
      ansible-playbook -i inventory.terraform.ini playbook.yml --syntax-check
      ansible-playbook -i inventory.terraform.ini playbook.yml
    SH
  }
}
