resource "aws_vpc" "main" {
  # checkov:skip=CKV2_AWS_11:flow logs not needed for development, cost effective
  cidr_block = var.vpc_cidr_block

  tags = {
    Name = var.vpc_name
  }
}

resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.vpc_name}-default-sg"
  }
}

resource "aws_subnet" "public" {
  count = length(var.public_subnet_names)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = var.public_subnet_names[count.index]
  }

}

resource "aws_subnet" "private" {
  count = length(var.private_subnet_names)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = var.private_subnet_names[count.index]
  }

}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = var.igw_name
  }
}

resource "aws_eip" "main" {
  domain = "vpc"

  tags = {
    Name = var.elastic_ip_name
  }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.main.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = var.nat_gateway_name
  }

  depends_on = [aws_internet_gateway.gw]
}

resource "aws_route_table" "default" {
  count  = length(var.public_subnet_names)
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = var.default_route
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = var.default_route_table_name
  }
}

resource "aws_route_table" "nat" {
  count  = length(var.private_subnet_names)
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = var.default_route
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = var.nat_route_table_name
  }
}

resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_names)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.default[count.index].id
}

resource "aws_route_table_association" "nat" {
  count = length(var.private_subnet_names)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.nat[count.index].id
}
