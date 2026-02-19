terraform {
    backend "s3" {
        bucket = "pipeline-ci-cd-wicek"
        key = "portfolio_na_dev_opsa/terraform.tfstate"
        region = "eu-north-1"
    }
}

provider "aws" {
    region = "eu-north-1"
}

resource "aws_security_group" "allow_web"{
    name = "Firewall Web"
    description = "Zezwolenie dla Web i SSH"

    ingress = [{
        description = "SSH"
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
        ipv6_cidr_blocks = []
        prefix_list_ids = []
        security_groups = []
        self = true
    },
    {
        description = "Web App"
        from_port = 5000
        to_port = 5000
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
        ipv6_cidr_blocks = []
        prefix_list_ids = []
        security_groups = []
        self = true
    }]

    egress = [{
        description = "Outcoming"
        from_port = 0
        to_port = 0
        protocol = -1
        cidr_blocks = ["0.0.0.0/0"]
        ipv6_cidr_blocks = []
        prefix_list_ids = []
        security_groups = []
        self = true
    }]
}

resource "aws_instance" "app_server" {
    ami = "ami-073130f74f5ffb161"
    instance_type = "t3.micro"
    vpc_security_group_ids = [aws_security_group.allow_web.id]
    
    user_data = <<-EOF
                #!/bin/bash
                sudo apt update
                sudo apt install docker.io -y
                sudo systemctl start docker
                sudo systemctl enable docker
                sudo docker run -d -p 5000:5000 --name backend wicevil/portfolio-backend:latest
                EOF

    tags = {
        name = "Portfolio-Server"
    }
}

output "s_public_ip" {
    description = "publiczne IP"
    value = aws_instance.app_server.public_ip
}

resource "aws_s3_bucket" "front_bucket" {
    bucket = "portfolio-front-aws"
}

resource "aws_s3_bucket_public_access_block" "publiczny_dostep" {
    bucket = aws_s3_bucket.front_bucket.id

    block_public_acls = false
    block_public_policy = false
    ignore_public_acls = false
    restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "pozwol_getObject" {
    bucket = aws_s3_bucket.front_bucket.id

    depends_on = [ aws_s3_bucket_public_access_block.publiczny_dostep ]

    policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
            Sid = "PublicReadGetObject"
            Effect = "Allow"
            Principal = "*"
            Action = "s3:GetObject"
            Resource = "${aws_s3_bucket.front_bucket.arn}/*"
            },
        ]
    })
}

resource "aws_s3_bucket_website_configuration" "stronaWWW" {
    bucket = aws_s3_bucket.front_bucket.id

    index_document {
        suffix = "index.html"
    }
}

resource "aws_s3_object" "index_html_file" {
    bucket = aws_s3_bucket.front_bucket.id
    key = "index.html"
    content = templatefile("../frontend/index.html", {
        backend_ip = aws_instance.app_server.public_ip
    })
    content_type = "text/html"
    etag = md5(templatefile("../frontend/index.html", {
        backend_ip = aws_instance.app_server.public_ip
    }))
}

output "frontend_url" {
    description = "Link do WWW"
    value = aws_s3_bucket_website_configuration.stronaWWW.website_endpoint
}

