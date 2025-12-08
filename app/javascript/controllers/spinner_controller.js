import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="spinner"
export default class extends Controller {
  connect() {
    console.log("Spinner connected!")
  }
  
  disconnect() {
    console.log("Spinner disconnected!")
  }
}
