variable "role" {
  type = string
}

source "amazon-ebs" "child" {
  ami_name      = "golden-${var.role}-{{timestamp}}"
  instance_type = "t3.micro"
  region        = "eu-north-1"
  ssh_username  = "ubuntu"

  source_ami_filter {
    filters = {
      "tag:Role"          = "base"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["self"]
  }

  tags = {
    Name = "golden-${var.role}"
    Role = var.role
  }
}

build {
  sources = ["source.amazon-ebs.child"]

  provisioner "shell" {
    inline = [
      "cloud-init status --wait",
      "sudo apt-get update",
      "sudo apt-get install -y --no-install-recommends ansible-core"
      ]
  }

  provisioner "ansible-local" {
    playbook_file   = "./ansible/site.yml"
    playbook_dir    = "./ansible"
    extra_arguments = ["--tags", "${var.role}"]
  }

  provisioner "shell" {
    inline = [
      "sudo apt-get purge -y --auto-remove ansible-core",
      "sudo apt-get clean",
      "rm -f ~/.ssh/authorized_keys"
      ]
  }
}