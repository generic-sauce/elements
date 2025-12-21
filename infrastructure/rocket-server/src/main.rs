#![feature(proc_macro_hygiene, decl_macro)]

#[macro_use] extern crate rocket;

use rocket::{get, routes, Config};
use rocket::fs::FileServer;
use rocket::response::Redirect;
use rocket::tokio;

#[get("/<path..>")]
fn redirect(path: std::path::PathBuf) -> Redirect {
    Redirect::to(format!("https://elements.generic-sauce.org/{}", path.display()))
}

#[rocket::main]
async fn main() -> Result<(), rocket::Error> {
    // HTTP -> HTTPS Redirect Server
    tokio::spawn(async {
        let config = Config {
            port: 8080,
            ..Config::default()
        };

        let _ = rocket::custom(config)
            .mount("/", routes![redirect])
            .launch()
            .await;
    });

    // Main Server
    let _ = rocket::build()
        .mount("/", FileServer::from("./static"))
        .launch()
        .await?;

    Ok(())
}
