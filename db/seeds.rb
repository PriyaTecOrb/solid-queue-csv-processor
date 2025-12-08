# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

puts "Clearing existing data..."
Contact.destroy_all
Import.destroy_all
Export.destroy_all

puts "Creating sample contacts..."
50.times do |i|
  Contact.create!(
    name: Faker::Name.name,
    email: "user#{i}@example.com",
    phone: "#{rand(100..999)}-#{rand(100..999)}-#{rand(1000..9999)}",
    company: Faker::Company.name,
    notes: Faker::Lorem.sentence
  )
end

puts "Created #{Contact.count} contacts"
puts "✅ Seeding complete!"