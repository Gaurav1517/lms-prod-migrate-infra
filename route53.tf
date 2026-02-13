############################
# Lookup Existing Hosted Zones
############################

data "aws_route53_zone" "user_frontend" {
  name         = var.user_frontend_domain
  private_zone = false
}

data "aws_route53_zone" "admin_frontend" {
  name         = var.admin_frontend_domain
  private_zone = false
}

############################
# Root Domain Records
############################

resource "aws_route53_record" "user_frontend_root" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = var.user_frontend_domain
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

resource "aws_route53_record" "admin_frontend_root" {
  zone_id = data.aws_route53_zone.admin_frontend.zone_id
  name    = var.admin_frontend_domain
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

############################
# Wildcard Tenant Records
############################

resource "aws_route53_record" "user_frontend_wildcard" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = "*.${var.user_frontend_domain}"
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

resource "aws_route53_record" "admin_frontend_wildcard" {
  zone_id = data.aws_route53_zone.admin_frontend.zone_id
  name    = "*.${var.admin_frontend_domain}"
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

############################
# API Records
############################

resource "aws_route53_record" "user_frontend_api" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = "${var.user_frontend_api_subdomain}.${var.user_frontend_domain}"
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

resource "aws_route53_record" "admin_frontend_api" {
  zone_id = data.aws_route53_zone.admin_frontend.zone_id
  name    = "${var.admin_frontend_api_subdomain}.${var.admin_frontend_domain}"
  type    = "A"
  ttl     = var.record_ttl

  records = [
    aws_eip.jenkins_app_eip["app-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}

############################
# TXT + CNAME Records
############################

resource "aws_route53_record" "user_frontend_txt" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = var.user_frontend_domain
  type    = "TXT"
  ttl     = var.record_ttl
  records = [var.txt_record_value]
}

resource "aws_route53_record" "user_frontend_dmarc_txt" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = "_dmarc.${var.user_frontend_domain}"
  type    = "TXT"
  ttl     = var.record_ttl
  records = [var.dmarc_txt_value]
}

resource "aws_route53_record" "user_frontend_brevo1_cname" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = "brevo1._domainkey.${var.user_frontend_domain}"
  type    = "CNAME"
  ttl     = var.record_ttl
  records = [var.brevo1_cname_value]
}

resource "aws_route53_record" "user_frontend_brevo2_cname" {
  zone_id = data.aws_route53_zone.user_frontend.zone_id
  name    = "brevo2._domainkey.${var.user_frontend_domain}"
  type    = "CNAME"
  ttl     = var.record_ttl
  records = [var.brevo2_cname_value]
}

############################
# Jenkins HTTPS Record (Elastic IP)
############################

resource "aws_route53_record" "jenkins_https" {
  zone_id = data.aws_route53_zone.admin_frontend.zone_id
  name    = "jenkins.${var.admin_frontend_domain}"
  type    = "A"
  ttl     = 300

  records = [
    aws_eip.jenkins_app_eip["jenkins-server"].public_ip
  ]

  depends_on = [aws_eip.jenkins_app_eip]
}
