<#
.SYNOPSIS
    Basic security checker for YOUR OWN website.

.DESCRIPTION
    Checks:
      1. Whether the site uses HTTPS
      2. Important security headers (HSTS, CSP, X-Frame-Options, etc.)
      3. Whether the server reveals its software name/version
      4. When the SSL certificate expires

    It only sends normal web requests (the same kind a browser sends).
    It does NOT attack, brute-force, or exploit anything.

.PARAMETER Url
    Website address, for example https://example.com

.PARAMETER SaveReport
    Optional. Saves the results as a text file in the "reports" folder.

.EXAMPLE
    .\check-site.ps1 -Url https://example.com

.EXAMPLE
    .\check-site.ps1 -Url example.com -SaveReport

.NOTES
    Only use this on websites you own or have written permission to test.
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$Url,

    [switch]$SaveReport
)

$ErrorActionPreference = "Stop"

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {
    # Ignore if not supported on this system
}

# Collected output lines (used for the optional report file)
$lines  = New-Object System.Collections.Generic.List[string]
$counts = @{ OK = 0; MISS = 0; WARN = 0; INFO = 0 }

# ---------------------------------------------------------------
# Helper: print one result line and remember it
# ---------------------------------------------------------------
function Add-Result {
    param(
        [string]$Status,
        [string]$Text
    )

    $color = switch ($Status) {
        "OK"   { "Green" }
        "MISS" { "Red" }
        "WARN" { "Yellow" }
        default { "Cyan" }
    }

    $line = "[{0,-4}] {1}" -f $Status, $Text
    Write-Host $line -ForegroundColor $color
    $lines.Add($line)
    $counts[$Status]++
}

# ---------------------------------------------------------------
# Helper: get HTTP response headers (names converted to lowercase)
# ---------------------------------------------------------------
function Get-SiteHeaders {
    param([string]$Target)

    $resp = $null
    try {
        # HEAD is fast and only asks for headers
        $resp = Invoke-WebRequest -Uri $Target -Method Head -UseBasicParsing -TimeoutSec 15
    } catch {
        # Some servers do not allow HEAD, so try GET
        $resp = Invoke-WebRequest -Uri $Target -Method Get -UseBasicParsing -TimeoutSec 15
    }

    $headers = @{}
    foreach ($key in $resp.Headers.Keys) {
        $value = $resp.Headers[$key]
        if ($value -is [array]) {
            $value = $value -join ", "
        }
        $headers[$key.ToString().ToLower()] = [string]$value
    }
    return $headers
}

# ---------------------------------------------------------------
# Helper: read the SSL certificate expiry date from the server
# ---------------------------------------------------------------
function Get-CertExpiry {
    param(
        [string]$HostName,
        [int]$Port = 443
    )

    $tcp = New-Object System.Net.Sockets.TcpClient
    $tcp.Connect($HostName, $Port)

    # The callback accepts any certificate. We only READ the expiry date here.
    $ssl = New-Object System.Net.Security.SslStream($tcp.GetStream(), $false, ({ $true }))
    try {
        $ssl.AuthenticateAsClient($HostName)
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 -ArgumentList $ssl.RemoteCertificate
        return $cert.NotAfter
    } finally {
        $ssl.Dispose()
        $tcp.Close()
    }
}

# ---------------------------------------------------------------
# 1. Validate the URL
# ---------------------------------------------------------------
$Url = $Url.Trim()
if ($Url -notmatch '^https?://') {
    $Url = "https://$Url"
}

$uri = $null
if (-not [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$uri)) {
    Write-Host "Invalid URL: $Url" -ForegroundColor Red
    Write-Host "Example of a valid URL: https://example.com" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host " Security check for: $Url" -ForegroundColor Cyan
Write-Host " Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm')" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

$lines.Add("Security check for: $Url")
$lines.Add("Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
$lines.Add("")

# ---------------------------------------------------------------
# 2. HTTPS check
# ---------------------------------------------------------------
Write-Host "--- HTTPS ---" -ForegroundColor White
if ($uri.Scheme -eq "https") {
    Add-Result "OK" "Site uses HTTPS"
} else {
    Add-Result "MISS" "Site does not use HTTPS (traffic is not encrypted)"
}

# ---------------------------------------------------------------
# 3. Security headers and server information
# ---------------------------------------------------------------
Write-Host ""
Write-Host "--- Security headers ---" -ForegroundColor White

try {
    $headers = Get-SiteHeaders -Target $Url

    $requiredHeaders = [ordered]@{
        "strict-transport-security" = "Strict-Transport-Security (HSTS) - forces HTTPS in browsers"
        "content-security-policy"   = "Content-Security-Policy (CSP) - helps stop XSS and code injection"
        "x-frame-options"           = "X-Frame-Options - helps stop clickjacking"
        "x-content-type-options"    = "X-Content-Type-Options - stops MIME type sniffing"
        "referrer-policy"           = "Referrer-Policy - controls how much URL info is shared"
        "permissions-policy"        = "Permissions-Policy - limits browser features like camera/mic"
    }

    foreach ($name in $requiredHeaders.Keys) {
        if ($headers.ContainsKey($name)) {
            Add-Result "OK" $requiredHeaders[$name]
        } else {
            Add-Result "MISS" $requiredHeaders[$name]
        }
    }

    Write-Host ""
    Write-Host "--- Information leaks ---" -ForegroundColor White

    if ($headers.ContainsKey("server")) {
        Add-Result "WARN" "Server header is visible: '$($headers['server'])' (hide the version if possible)"
    } else {
        Add-Result "OK" "Server header is hidden"
    }

    if ($headers.ContainsKey("x-powered-by")) {
        Add-Result "WARN" "X-Powered-By is visible: '$($headers['x-powered-by'])' (remove this header)"
    } else {
        Add-Result "OK" "X-Powered-By header is hidden"
    }

} catch {
    Add-Result "MISS" "Could not fetch headers: $($_.Exception.Message)"
}

# ---------------------------------------------------------------
# 4. SSL certificate expiry
# ---------------------------------------------------------------
Write-Host ""
Write-Host "--- SSL certificate ---" -ForegroundColor White

if ($uri.Scheme -eq "https") {
    try {
        $expiry   = Get-CertExpiry -HostName $uri.Host
        $daysLeft = [int][math]::Floor(($expiry - (Get-Date)).TotalDays)
        $expiryText = $expiry.ToString("yyyy-MM-dd")

        if ($daysLeft -lt 0) {
            Add-Result "MISS" "SSL certificate EXPIRED on $expiryText"
        } elseif ($daysLeft -lt 14) {
            Add-Result "WARN" "SSL expires in $daysLeft days ($expiryText). Renew it now!"
        } else {
            Add-Result "OK" "SSL is valid for $daysLeft more days (expires $expiryText)"
        }
    } catch {
        Add-Result "MISS" "Could not read SSL certificate: $($_.Exception.Message)"
    }
} else {
    Add-Result "INFO" "Skipped SSL check because the site is not HTTPS"
}

# ---------------------------------------------------------------
# 5. Summary
# ---------------------------------------------------------------
Write-Host ""
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host (" Summary: {0} OK, {1} missing, {2} warnings" -f $counts.OK, $counts.MISS, $counts.WARN) -ForegroundColor Cyan

if ($counts.MISS -eq 0 -and $counts.WARN -eq 0) {
    Write-Host " Great! No problems found." -ForegroundColor Green
} else {
    Write-Host " Fix the [MISS] items first, then the [WARN] items." -ForegroundColor Yellow
}
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

$lines.Add("")
$lines.Add("Summary: $($counts.OK) OK, $($counts.MISS) missing, $($counts.WARN) warnings")

# ---------------------------------------------------------------
# 6. Optional: save report
# ---------------------------------------------------------------
if ($SaveReport) {
    $reportDir = Join-Path $PSScriptRoot "reports"
    if (-not (Test-Path $reportDir)) {
        New-Item -ItemType Directory -Path $reportDir | Out-Null
    }

    $safeName   = ($uri.Host -replace '[^a-zA-Z0-9\.-]', '_')
    $reportFile = Join-Path $reportDir ("{0}_{1}.txt" -f $safeName, (Get-Date -Format "yyyyMMdd_HHmmss"))
    $lines | Set-Content -Path $reportFile -Encoding UTF8

    Write-Host "Report saved to: $reportFile" -ForegroundColor Cyan
}
