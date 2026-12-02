import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "picker"];

  connect() {
    this.syncPicker();
  }

  syncPicker() {
    const color = this.inputTarget.value;

    if (/^#[0-9a-f]{6}$/i.test(color)) {
      this.pickerTarget.value = color;
    } else if (/^#[0-9a-f]{3}$/i.test(color)) {
      this.pickerTarget.value = "#" + [...color.slice(1)].map(channel => channel.repeat(2)).join("");
    }
  }

  pickColor() {
    this.inputTarget.value = this.pickerTarget.value;
    this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }));
  }
}
