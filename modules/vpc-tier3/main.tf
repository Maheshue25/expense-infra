# create VPC
resource "aws_vpc" "expense_vpc" {
  cidr_block = var.vpc_cidr
  tags = {
    Name        = "${var.project_name}-${var.environment}-vpc"
  }
}

# create internet gateway
resource "aws_internet_gateway" "expense_igw" {
  vpc_id = aws_vpc.expense_vpc.id
  tags = {
    Name        = "${var.project_name}-${var.environment}-igw"
  }
}

#create public subnets using for loop
resource "aws_subnet" "public" {
    count = length(var.public_subnet_cidrs)
    vpc_id = aws_vpc.expense_vpc.id
    cidr_block = var.public_subnet_cidrs[count.index]
    availability_zone = var.availability_zones[count.index]
    map_public_ip_on_launch = true #used to automatically assign public IPs to instances launched in this subnet
    tags = {
        Name        = "${var.project_name}-${var.environment}-public-${count.index + 1}"
    }
}

#create private subnets using for loop
resource "aws_subnet" "private" {
    count = length(var.private_subnet_cidrs)
    vpc_id = aws_vpc.expense_vpc.id
    cidr_block = var.private_subnet_cidrs[count.index]
    availability_zone = var.availability_zones[count.index] #we are using the same availability zones for private subnets as we are using for public subnets, so that we can create a public and private subnet in each availability zone, which will provide high availability for our application.
    tags = {
        Name        = "${var.project_name}-${var.environment}-private-${count.index + 1}"
    }
}

#create database subnets using for loop
resource "aws_subnet" "database" {
    count = length(var.database_subnet_cidrs)
    vpc_id = aws_vpc.expense_vpc.id
    cidr_block = var.database_subnet_cidrs[count.index]
    availability_zone = var.availability_zones[count.index] #we are using the same availability zones for database subnets as we are using for public and private subnets, so that we can create a public, private and database subnet in each availability zone, which will provide high availability for our application.
    tags = {
        Name        = "${var.project_name}-${var.environment}-database-${count.index + 1}"
    }
}

# create route table for public subnets
resource "aws_route_table" "public_rt" {
    vpc_id = aws_vpc.expense_vpc.id
    tags = {
        Name        = "${var.project_name}-${var.environment}-public-rt"
    }
}

# create route table for private subnets
resource "aws_route_table" "private_rt" {
    vpc_id = aws_vpc.expense_vpc.id
    tags = {
        Name        = "${var.project_name}-${var.environment}-private-rt"
    }
}

# create route table for database subnets
resource "aws_route_table" "database_rt" {
    vpc_id = aws_vpc.expense_vpc.id
    tags = {
        Name        = "${var.project_name}-${var.environment}-database-rt"
    }
}

# create route to internet gateway in public route table
resource "aws_route" "public_rt_internet" {
    route_table_id = aws_route_table.public_rt.id
    destination_cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.expense_igw.id
}

# create elastic IP for NAT gateway
resource "aws_eip" "nat_eip" {
    depends_on = [ aws_internet_gateway.expense_igw] 
    tags = {
        Name        = "${var.project_name}-${var.environment}-nat-eip"
    }
}   

# create NAT gateway in the first public subnet
resource "aws_nat_gateway" "nat_gw" {
    allocation_id = aws_eip.nat_eip.id
    subnet_id = aws_subnet.public[0].id
    tags = {
        Name        = "${var.project_name}-${var.environment}-nat-gw"
    }
}

# create route to NAT gateway in private route table
resource "aws_route" "private_rt_nat" {
    route_table_id = aws_route_table.private_rt.id
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gw.id
}

# create route to NAT gateway in database route table
resource "aws_route" "database_rt_nat" {
    route_table_id = aws_route_table.database_rt.id
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gw.id
}

# associate public subnets with public route table
resource "aws_route_table_association" "public_rt_assoc" {
    count = length(var.public_subnet_cidrs)
    subnet_id = aws_subnet.public[count.index].id
    route_table_id = aws_route_table.public_rt.id
}

# associate private subnets with private route table
resource "aws_route_table_association" "private_rt_assoc" {
    count = length(var.private_subnet_cidrs)
    subnet_id = aws_subnet.private[count.index].id
    route_table_id = aws_route_table.private_rt.id
}

# associate database subnets with database route table
resource "aws_route_table_association" "database_rt_assoc" {
    count = length(var.database_subnet_cidrs)
    subnet_id = aws_subnet.database[count.index].id
    route_table_id = aws_route_table.database_rt.id
}

# create security group for frontend instances
resource "aws_security_group" "frontend_sg" {
    name = "${var.project_name}-${var.environment}-frontend-sg"
    description = "Security group for frontend instances"
    vpc_id = aws_vpc.expense_vpc.id

    ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

# create security group for backend instances
resource "aws_security_group" "backend_sg" {
    name = "${var.project_name}-${var.environment}-backend-sg"
    description = "Security group for backend instances"
    vpc_id = aws_vpc.expense_vpc.id

    ingress {
        from_port = 8080
        to_port = 8080
        protocol = "tcp"
        cidr_blocks = ["aws_security_group.frontend_sg.id"] #allowing traffic from frontend security group to backend security group on port 8080, so that frontend instances can communicate with backend instances on port 8080 to serve the application to the users.
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

# create security group for database instances
resource "aws_security_group" "database_sg" {
    name = "${var.project_name}-${var.environment}-database-sg"
    description = "Security group for database instances"
    vpc_id = aws_vpc.expense_vpc.id

    ingress {
        from_port = 3306
        to_port = 3306
        protocol = "tcp"
        cidr_blocks = ["aws_security_group.backend_sg.id"] #allowing traffic from backend security group to database security group on port 3306, so that backend instances can communicate with database instances on port 3306 to serve the application to the users.
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"] 
    }
}