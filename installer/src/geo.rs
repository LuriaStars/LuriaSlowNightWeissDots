//! City search for the day/night scheme, through the same free Open-Meteo
//! geocoding service install.sh uses (no account). Coordinates are rounded to
//! 2 decimals (~1 km): plenty for sunrise/sunset, vaguer than a street.

use serde::Deserialize;

#[derive(Clone, PartialEq)]
pub struct Place {
    pub label: String,
    pub lat: f64,
    pub lon: f64,
}

#[derive(Deserialize)]
struct Response {
    #[serde(default)]
    results: Vec<Hit>,
}

#[derive(Deserialize)]
struct Hit {
    name: String,
    latitude: f64,
    longitude: f64,
    admin1: Option<String>,
    country: Option<String>,
}

pub async fn search(city: &str) -> Result<Vec<Place>, String> {
    let url = format!(
        "https://geocoding-api.open-meteo.com/v1/search?name={}&count=5&language=en&format=json",
        encode(city)
    );
    let out = tokio::process::Command::new("curl")
        .args(["-fsS", "--max-time", "10", &url])
        .output()
        .await
        .map_err(|e| format!("couldn't run curl: {e}"))?;
    if !out.status.success() {
        return Err("Couldn't reach the lookup service.".into());
    }
    let resp: Response = serde_json::from_slice(&out.stdout).map_err(|_| "Unexpected answer from the lookup service.".to_string())?;
    let round = |x: f64| (x * 100.0).round() / 100.0;
    Ok(resp
        .results
        .into_iter()
        .map(|h| Place {
            label: [Some(h.name), h.admin1, h.country].into_iter().flatten().collect::<Vec<_>>().join(", "),
            lat: round(h.latitude),
            lon: round(h.longitude),
        })
        .collect())
}

/// Percent-encode for a query parameter
fn encode(s: &str) -> String {
    s.bytes()
        .map(|b| match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => (b as char).to_string(),
            _ => format!("%{b:02X}"),
        })
        .collect()
}
