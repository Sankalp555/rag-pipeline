// The frontend talks only to FastAPI. Qdrant credentials never come here.
const API_BASE = "http://127.0.0.1:8000";

const apiButton = document.querySelector("#check-api");
const qdrantButton = document.querySelector("#check-qdrant");
const apiResult = document.querySelector("#api-result");
const qdrantResult = document.querySelector("#qdrant-result");

apiButton.addEventListener("click", () => {
  requestStatus("/health", apiButton, apiResult);
});

qdrantButton.addEventListener("click", () => {
  requestStatus("/health/qdrant", qdrantButton, qdrantResult);
});

async function requestStatus(path, button, output) {
  button.disabled = true;
  output.className = "result";
  output.textContent = "Checking...";

  try {
    const response = await fetch(`${API_BASE}${path}`);
    const body = await response.json();
    const payload = {
      http_status: response.status,
      body,
    };
    output.textContent = JSON.stringify(payload, null, 2);
    const ok = response.ok && body.status === "ok";
    output.classList.add(ok ? "ok" : "error");
  } catch (error) {
    output.textContent = `Request failed. Is the API running at ${API_BASE}?\n${error}`;
    output.classList.add("error");
  } finally {
    button.disabled = false;
  }
}
