# priv/repo/seeds.exs

alias ErrorApi.Projects

# Create default projects
default_projects = [
  %{
    name: "Consumer App",
    code: "consumer-app",
    description: "Mobile application for end consumers"
  },
  %{
    name: "Merchant App",
    code: "merchant-app",
    description: "Mobile application for merchants"
  },
  %{
    name: "Admin Portal",
    code: "admin-portal",
    description: "Web portal for administrators"
  },
  %{
    name: "Payment Gateway",
    code: "payment-gateway",
    description: "Payment processing system"
  }
]

Enum.each(default_projects, fn project_attrs ->
  case Projects.get_project_by_code(project_attrs.code) do
    nil ->
      {:ok, project} = Projects.create_project(project_attrs)
      IO.puts("✅ Created project: #{project.name} (#{project.code})")
    existing ->
      IO.puts("⏭️  Project already exists: #{existing.name} (#{existing.code})")
  end
end)

IO.puts("\n🎉 Seed data completed!")
IO.puts("You can now create error messages for these projects.")
