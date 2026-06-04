variable "project_name" {
    type = string
    description = "The name of the project. Used for tagging and naming resources."
}

variable "environment" {
    type = string
    description = "The environment for the resources (e.g., dev, staging, prod). Used for tagging and naming resources."
}

variable "vpc_cidr" {
    type = string
    description = "The CIDR block for the VPC."
}

variable "availability_zones" {
    type = list(string)
    description = "List of availability zones to use for subnets."
    default = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
    type = list(string)
    description = "List of CIDR blocks for public subnets."
    default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
    type = list(string)
    description = "List of CIDR blocks for private subnets."
    default = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "database_subnet_cidrs" {
    type = list(string)
    description = "List of CIDR blocks for database subnets."
    default = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "ec2_instance_type" {
    type = string
    description = "The instance type for frontend, backend, and database EC2 instances."
    default = "t3.micro"
}