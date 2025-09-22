# Configura o provedor que vamos usar (AWS) e a região.
provider "aws" {
  region = "us-east-2" # A mesma região da sua instância
}

# Define o Grupo de Segurança (o nosso "porteiro")
resource "aws_security_group" "stockhub_sg" {
  name        = "stockhub-sg-terraform"
  description = "Security group para a aplicacao StockHub"

  # Regra de entrada para SSH (porta 22) para que possamos conectar
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Libera para qualquer IP
  }

  # Regra de entrada para a nossa aplicação (porta 8080)
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Regra para permitir todo o tráfego de saída (necessário para baixar coisas da internet)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Define a nossa Instância EC2 (a máquina virtual)
resource "aws_instance" "stockhub_server" {
  ami           = "ami-0cfde0ea8edd312d4"      # ID da AMI do Ubuntu 24.04 que você usou
  instance_type = "t3.micro"                    # O mesmo tipo de instância
  key_name      = "serverdevops"                # O nome do seu par de chaves (.pem)
  
  # Associa a instância ao Grupo de Segurança que criamos acima
  vpc_security_group_ids = [aws_security_group.stockhub_sg.id]

  # Esta é a parte MÁGICA: um script que roda automaticamente quando a máquina é criada.
  # Ele instala o Docker, cria a rede e roda o seu contêiner!
  user_data = <<-EOF
              #!/bin/bash
              sudo apt-get update
              sudo apt-get install -y docker.io
              sudo systemctl start docker
              sudo systemctl enable docker
              sudo docker network create stockhub-network
              sudo docker pull davvi1/stockhub:latest
              sudo docker run -d --name stockhub-app --network stockhub-network -p 8080:80 davvi1/stockhub:latest
              EOF

  # Tags para organizar nossos recursos
  tags = {
    Name = "StockHub-Server-Terraform"
  }
}

# Este bloco cria uma "saída" que mostrará o IP público da instância quando ela for criada.
output "public_ip" {
  value = aws_instance.stockhub_server.public_ip
}
