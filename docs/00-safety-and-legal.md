# 0. Safety and legal basics ⚠️

Read this **before** you deploy anything. In this lab you deliberately put a *vulnerable* application on the
internet. That is useful, and it is also your responsibility.

## The golden rules

1. 🎯 **Only attack systems you own.** The attack script and tools in this repo are for **your own lab**. Testing
   other people's systems without written permission is illegal in most countries.
2. 🧪 **Never put real data in the lab.** No real passwords, personal data, API keys or company information.
3. 🧱 **Assume the vulnerable server will be taken over.** Design so that it does not matter (see below).
4. 📜 **Read your cloud provider's rules.** AWS holds you responsible for what your instances do. Read the AWS
   Acceptable Use Policy and your account emails. If your server attacks others, AWS can suspend your account.

## How this repo keeps the AWS side safe

| Protection | How it is done |
|------------|----------------|
| Isolated network | Its own VPC with nothing else in it |
| No cloud credentials | **No IAM role** is attached. Metadata service v2 only, with hop limit 1 so containers cannot reach it |
| Locked-down outbound traffic | `lockdown_egress = true` blocks nearly all outbound traffic after setup, so a hijacked server cannot attack others |
| Admin access | SSH only from **your** IP address (Terraform refuses `0.0.0.0/0`) |
| Contained app | Juice Shop runs in Docker with dropped capabilities, memory and process limits |
| Disposable | Everything is code. Destroy and recreate it any time with Terraform |
| Cost control | Optional monthly budget alert (`budget_email`) |
| Encrypted disk | EBS root volume encryption on |

## When something looks wrong

- You get an AWS abuse or security email: **stop the instance first** (`terraform destroy`), then read the email.
- The server behaves strangely or CPU is pegged: assume compromise, **destroy and rebuild**. Do not try to clean it.
- You accidentally committed a secret to Git: rotate it immediately. Deleting the file in a later commit is not
  enough because it stays in the history.

## Publishing your results responsibly

- Mask IP addresses (`1.2.x.x`), defang URLs (`hxxp://evil[.]com`) and never publish passwords that were typed by
  visitors. Real users sometimes mistype their own password into a honeypot.
- Never publish your server's real IP, AWS account ID, keys, webhook URLs or raw logs.
- GeoIP shows where an IP is **registered**, not where the attacker is.

## Costs

The lab costs real money while it runs (roughly **$15-25 per month**: a small EC2 instance plus a public IPv4
address). Set `budget_email`, and run `terraform destroy` when you take a break.
