#!/bin/bash

sudo rm -r /var/www/elements
sudo cp -r ./static /var/www/elements
sudo chown -R www-data:www-data /var/www/elements
