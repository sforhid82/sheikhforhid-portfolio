# Configure the GitHub Provider
provider "github" {
    token = var.github_token

}

variable "github_token" {
  type      = string
  sensitive = true
}

resource "github_repository" "portfolio" {
  name        = "sheikhforhid-portfolio"
  description = "My personal portfolio of projects."
  visibility  = "public"   # change to "private" if you don’t want it visible to everyone
}
