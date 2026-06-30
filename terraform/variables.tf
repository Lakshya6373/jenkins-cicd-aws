variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "cluster_name" {
  type    = string
  default = "devops-lab"
}

variable "jenkins_namespace" {
  type    = string
  default = "jenkins"
}

variable "ecr_repo_name" {
  type    = string
  default = "devops-lab"
}
