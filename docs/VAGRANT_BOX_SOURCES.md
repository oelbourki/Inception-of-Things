# Changing Vagrant Box Download Sources

This guide explains different ways to change where Vagrant downloads virtual boxes from.

## Option 1: Use a Custom Box URL

You can specify a direct URL to a box file:

```ruby
# Direct URL to a box file
config.vm.box = "https://example.com/path/to/ubuntu-bionic64.box"

# Or use box_url for more control
config.vm.box = "my-custom-box"
config.vm.box_url = "https://example.com/path/to/ubuntu-bionic64.box"
```

## Option 2: Use a Local Box File

If you've downloaded the box file manually, you can reference it locally:

```ruby
# Local file path
config.vm.box = "/path/to/local/ubuntu-bionic64.box"
```

## Option 3: Use a Different Box Catalog

Instead of the default `ubuntu/bionic64`, you can use other catalogs:

```ruby
# HashiCorp catalog
config.vm.box = "hashicorp/ubuntu-18.04"

# Custom catalog
config.vm.box = "mycompany/ubuntu-18.04"
```

## Option 4: Add Custom Box Catalogs

You can add custom box catalogs to Vagrant:

```bash
# Add a custom catalog
vagrant box add --provider virtualbox --box-version 1.0.0 \
  --box-url https://example.com/boxes.json mycompany/ubuntu-18.04
```

## Option 5: Environment Variables

Set environment variables to control box downloads:

```bash
# Set custom box catalog URL
export VAGRANT_BOX_CATALOG_URL="https://mycompany.com/boxes.json"

# Set custom download directory
export VAGRANT_BOX_DOWNLOAD_PATH="/custom/download/path"
```

## Option 6: Vagrant Global Configuration

Create a global Vagrant configuration file:

```bash
# Create global config
mkdir -p ~/.vagrant.d
cat > ~/.vagrant.d/Vagrantfile << EOF
Vagrant.configure("2") do |config|
  # Global box catalog settings
  config.vm.box_download_insecure = true
  config.vm.box_download_ca_cert = "/path/to/ca-cert.pem"
end
EOF
```

## Example: Using a Custom Box Source

Here's how to modify your Vagrantfile to use a custom box source:

```ruby
Vagrant.configure("2") do |config|
  # Use a custom box URL
  config.vm.box = "mycompany/ubuntu-18.04"
  config.vm.box_url = "https://mycompany.com/boxes/ubuntu-18.04.box"
  
  # Or use a local file
  # config.vm.box = "/local/path/to/ubuntu-18.04.box"
  
  # Rest of your configuration...
end
```

## Downloading Boxes Manually

If you want to download boxes manually and use them locally:

```bash
# Download a box manually
wget https://vagrantcloud.com/ubuntu/boxes/bionic64/versions/20200907.0.0/providers/virtualbox.box

# Add it to Vagrant
vagrant box add ubuntu/bionic64 virtualbox.box

# Or reference it directly in Vagrantfile
# config.vm.box = "./virtualbox.box"
```

## Troubleshooting

- **SSL/TLS issues**: Use `config.vm.box_download_insecure = true` for self-signed certificates
- **Slow downloads**: Consider using a local mirror or downloading manually
- **Authentication**: Some private catalogs require authentication tokens

## Best Practices

1. **Version pinning**: Always specify box versions for reproducibility
2. **Local caching**: Download boxes once and reuse them
3. **Security**: Verify box sources and checksums
4. **Documentation**: Document your custom box sources in your project
