packer {
  required_plugins {
    amazon = {
      version = ">= 1.3.0"
      source  = "github.com/hashicorp/amazon"
    }
    ansible = {
      version = ">= 1.1.0"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

source "amazon-ebs" "base" {
  ami_name      = "golden-base-{{timestamp}}"
  instance_type = "t3.micro"
  region        = "eu-north-1"
  ssh_username  = "ubuntu"

  source_ami_filter {
    filters = {
      name                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["099720109477"]
  }

  tags = {
    Name = "golden-base"
    Role = "base"
  }
}

build {
  sources = [
    "source.amazon-ebs.base"
  ]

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
    extra_arguments = ["--tags", "common"]
    clean_staging_directory = true
  }

  provisioner "shell" {
    inline = [
      "sudo apt-get purge -y --auto-remove ansible-core",
      "sudo apt-get clean",
      "rm -f ~/.ssh/authorized_keys"
      ]
  }
}
