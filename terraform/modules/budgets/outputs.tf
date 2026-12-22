output "budget_id" {
  description = "Budget ID"
  value       = aws_budgets_budget.main.id
}

output "budget_name" {
  description = "Budget name"
  value       = aws_budgets_budget.main.name
}
