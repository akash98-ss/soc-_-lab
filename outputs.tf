output "web_public_ip" {
  description = "Public IP of the vulnerable web target."
  value       = aws_instance.web.public_ip
}

output "web_url" {
  value = "http://${aws_instance.web.public_ip}"
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/<your-private-key> ubuntu@${aws_instance.web.public_ip}"
}

output "next_step" {
  value = "Wait ~5 minutes for first boot, then follow docs/04-wireguard-tunnel.md"
}
