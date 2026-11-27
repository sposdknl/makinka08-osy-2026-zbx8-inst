IMAGE_NAME = "bento/debian-13"
HOST_NAME = "spos-debian13-moskalova"

Vagrant.configure("2") do |config|

    config.ssh.insert_key = false

    config.vm.define "debian" do |debian|

        debian.vm.box = IMAGE_NAME
        debian.vm.hostname = HOST_NAME

        debian.vm.network "forwarded_port",
            guest: 22,
            host: 2206,
            host_ip: "127.0.0.1",
            id: "ssh"

        debian.vm.network "forwarded_port",
            guest: 80,
            host: 8080,
            host_ip: "127.0.0.1",
            id: "http"

        debian.vm.provider "virtualbox" do |v|
            v.name = "Zabbix-Server-8"
            v.memory = 2048
            v.cpus = 2
        end

        debian.vm.provision "shell",
            path: "provision.sh"

    end
end
