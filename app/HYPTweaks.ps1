param([switch]$SelfTest)

# ============================================================================
#  HYP Tweaks - Windows 10 / 11 optimizer
#  Run "HYP Tweaks.exe" from the install folder (or "HYP Tweaks.cmd" from the
#  project root) for an elevated launch.
# ============================================================================

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Xaml

# The UI font ships with the app (fonts\Outfit-*.ttf) so the window looks the same
# on machines that do not have Outfit installed. WPF resolves the regular,
# semibold and bold faces from that folder; without the folder the window falls
# back to Segoe UI.
$script:AppFont = 'Segoe UI'
$fontDir = Join-Path $PSScriptRoot 'fonts'
try {
    $candidate = [System.Windows.Media.FontFamily]::new("$fontDir\#Outfit")
    $probe = [System.Windows.Media.Typeface]::new($candidate, [System.Windows.FontStyles]::Normal, [System.Windows.FontWeights]::Normal, [System.Windows.FontStretches]::Normal)
    $glyphs = $null
    if ($probe.TryGetGlyphTypeface([ref]$glyphs)) { $script:AppFont = $candidate }
}
catch { }

. (Join-Path $PSScriptRoot 'Lib.ps1')
. (Join-Path $PSScriptRoot 'Catalog.ps1')
. (Join-Path $PSScriptRoot 'CatalogExtra.ps1')
. (Join-Path $PSScriptRoot 'DiscordAuth.ps1')
. (Join-Path $PSScriptRoot 'DiscordPresence.ps1')

Initialize-AppEnvironment
Initialize-AppTypes

# One window per desktop session: two instances would both replay state.json and could
# overwrite each other's saved original values.
if (-not $SelfTest) {
    $createdNew = $false
    $script:InstanceMutex = New-Object System.Threading.Mutex($true, 'HYP Tweaks single instance', [ref]$createdNew)
    if (-not $createdNew) {
        [System.Windows.MessageBox]::Show('HYP Tweaks is already running.', 'HYP Tweaks', 'OK', 'Information') | Out-Null
        [Environment]::Exit(0)
    }
}

# ------------------------------------------------------------------ themes ---

$script:Themes = @{
    Dark = @{
        Bg = '#0B0808'; Header = '#120C0D'; Card = '#171011'; CardBorder = '#2A1C1E'; CardHover = '#3B2629'
        Input = '#1B1213'; Divider = '#241718'; Text = '#F6EEEE'; TextSoft = '#B39A9C'; TextDim = '#8B7476'
        Accent = '#FF4D5E'; AccentHover = '#FF6A78'; AccentPressed = '#E23A4B'; AccentText = '#1B0508'
        AccentSoft = '#2A1215'; AccentBorder = '#7A1B24'
        Btn = '#1F1517'; BtnHover = '#2B1D1F'; BtnPressed = '#372528'
        TrackOff = '#2E2123'; TrackOffBorder = '#463031'; ThumbOff = '#8A7173'
        TrackOn = '#4A1218'; TrackOnBorder = '#8E1F2A'; ScrollThumb = '#3C2A2C'; LogBg = '#0A0707'
        Warn = '#FFB020'; WarnBg = '#241C0E'; WarnBorder = '#4A3A18'
        Ok = '#3ED598'; OkBg = '#10241C'
        RiskLowFg = '#4ADE80'; RiskLowBg = '#0F241C'
        RiskMedFg = '#FFB020'; RiskMedBg = '#241C0E'
        RiskHighFg = '#FF4D5E'; RiskHighBg = '#2A1215'
    }
    Light = @{
        Bg = '#FDF2F2'; Header = '#FFFFFF'; Card = '#FFFFFF'; CardBorder = '#F1DBDB'; CardHover = '#FFE7E7'
        Input = '#FBEEEE'; Divider = '#F3E2E2'; Text = '#241A1B'; TextSoft = '#6E5A5C'; TextDim = '#9C8586'
        Accent = '#E2464F'; AccentHover = '#F05B63'; AccentPressed = '#C93A43'; AccentText = '#FFFFFF'
        AccentSoft = '#FDE8E9'; AccentBorder = '#F3B9BC'
        Btn = '#FBEAEA'; BtnHover = '#F6DADA'; BtnPressed = '#EFC9C9'
        TrackOff = '#F3E3E3'; TrackOffBorder = '#E4CCCC'; ThumbOff = '#C6AAAA'
        TrackOn = '#FBDDE0'; TrackOnBorder = '#F0AEB4'; ScrollThumb = '#DEC2C2'; LogBg = '#FBF4F4'
        Warn = '#A3610A'; WarnBg = '#FFF4E1'; WarnBorder = '#EAC68F'
        Ok = '#0F7B52'; OkBg = '#E9F7F0'
        RiskLowFg = '#0F7B52'; RiskLowBg = '#EAF7F0'
        RiskMedFg = '#A3610A'; RiskMedBg = '#FFF4E1'
        RiskHighFg = '#D32F2F'; RiskHighBg = '#FDECEC'
    }
    # Vice City: the GTA VI teaser palette - deep plum night #1E0A2E, wine
    # #6E1642, sunset red #B5283A, orange #E85A22, tangerine #F79B2A and gold
    # #FBCB4A. Like the key art the window is an orange-to-gold sunset wash
    # (BgGradient) with the cards floating on it as dark plum panels; the accent
    # is sunset orange. Vice City Light is the same wash in daylight - the violet
    # to ember sunset lightened into lavender, orchid, pink and apricot over white
    # cards - with the theme violet as its accent.
    'Vice City' = @{
        Bg = '#2B0F2C'; BgGradient = @('#2B0F2C', '#7E2140', '#C9452A', '#F28C24', '#FBC24A')
        Header = '#200A22'; Card = '#2A1A20'; CardBorder = '#553039'; CardHover = '#38232A'
        Input = '#2F1D22'; Divider = '#4E3138'; Text = '#FFF3E0'; TextSoft = '#EBC9A4'; TextDim = '#D6AE88'
        Accent = '#FF9E2C'; AccentHover = '#FFB75E'; AccentPressed = '#E07C12'; AccentText = '#2A1000'
        AccentSoft = '#3A1E0E'; AccentBorder = '#FF9E2C'
        Btn = '#33202A'; BtnHover = '#422A33'; BtnPressed = '#50343C'
        TrackOff = '#3A2629'; TrackOffBorder = '#553437'; ThumbOff = '#C7A08C'
        TrackOn = '#4A2208'; TrackOnBorder = '#FF9E2C'; ScrollThumb = '#63404A'; LogBg = '#1C0F18'
        Warn = '#FBCB4A'; WarnBg = '#2E2109'; WarnBorder = '#5A4416'
        Ok = '#4ED9A5'; OkBg = '#12291F'
        RiskLowFg = '#4ED9A5'; RiskLowBg = '#12291F'
        RiskMedFg = '#FBCB4A'; RiskMedBg = '#2E2109'
        RiskHighFg = '#FF6B5A'; RiskHighBg = '#3A1418'
    }
    # Vice City Light is the Vice City wash in daylight: the violet to orchid
    # to magenta to ember sunset of the key art, lightened into a lavender to
    # apricot page, white cards and the violet of the theme as the accent.
    'Vice City Light' = @{
        Bg = '#FAF2FD'; BgGradient = @('#EFE7FF', '#F4E6FB', '#FAE6F2', '#FCE5DE', '#FDEDD6')
        Header = '#FBF7FF'; Card = '#FFFFFF'; CardBorder = '#E9DAF0'; CardHover = '#FBF4FE'
        Input = '#FDFAFF'; Divider = '#EEE1F4'; Text = '#2A1533'; TextSoft = '#5E4370'; TextDim = '#7B6189'
        Accent = '#6D28D9'; AccentHover = '#7C3AED'; AccentPressed = '#5B21B6'; AccentText = '#FFFFFF'
        AccentSoft = '#F1E9FE'; AccentBorder = '#D6BEFA'
        Btn = '#F5EDFE'; BtnHover = '#ECE0FB'; BtnPressed = '#E2D2F7'
        TrackOff = '#F3E9F7'; TrackOffBorder = '#E3D2EC'; ThumbOff = '#B49BC4'
        TrackOn = '#EEE2FC'; TrackOnBorder = '#9F7BDF'; ScrollThumb = '#DBCCE8'; LogBg = '#FDFBFF'
        Warn = '#8F5B0A'; WarnBg = '#FEF5DC'; WarnBorder = '#E9C88E'
        Ok = '#0E7350'; OkBg = '#E9F7F0'
        RiskLowFg = '#0E7350'; RiskLowBg = '#EAF7F0'
        RiskMedFg = '#8F5B0A'; RiskMedBg = '#FEF5DC'
        RiskHighFg = '#A8232F'; RiskHighBg = '#FCE7E9'
    }
}

# Order of the theme cards in Settings.
$script:ThemeOrder = @('Dark', 'Light', 'Vice City', 'Vice City Light')

$script:SettingsPath = Join-Path $script:DataDir 'settings.json'

function Get-SavedTheme {
    try {
        if (Test-Path -LiteralPath $script:SettingsPath) {
            $raw = Get-Content -LiteralPath $script:SettingsPath -Raw -Encoding UTF8
            if ($raw -and $raw.Trim().Length -gt 0) {
                $name = [string]($raw | ConvertFrom-Json).Theme
                if ($name -and $script:Themes.ContainsKey($name)) { return $name }
            }
        }
    }
    catch { }
    return 'Dark'
}

function Get-UiSetting([string]$name, $default) {
    try {
        if (Test-Path -LiteralPath $script:SettingsPath) {
            $raw = Get-Content -LiteralPath $script:SettingsPath -Raw -Encoding UTF8
            if ($raw -and $raw.Trim().Length -gt 0) {
                $prop = ($raw | ConvertFrom-Json).PSObject.Properties[$name]
                if ($prop -and $null -ne $prop.Value) { return $prop.Value }
            }
        }
    }
    catch { }
    return $default
}

# settings.json also holds the update flags, so writes merge into the existing file
# instead of replacing it - a theme switch must not forget a skipped version.
function Save-UiSetting([string]$name, $value) {
    try {
        $bag = [ordered]@{}
        if (Test-Path -LiteralPath $script:SettingsPath) {
            $raw = Get-Content -LiteralPath $script:SettingsPath -Raw -Encoding UTF8
            if ($raw -and $raw.Trim().Length -gt 0) {
                foreach ($prop in ($raw | ConvertFrom-Json).PSObject.Properties) { $bag[$prop.Name] = $prop.Value }
            }
        }
        $bag[$name] = $value
        ($bag | ConvertTo-Json) | Set-Content -LiteralPath $script:SettingsPath -Encoding UTF8
    }
    catch { }
}

function Save-UiSettings {
    Save-UiSetting 'Theme' $script:ThemeName
}

$script:ThemeName = Get-SavedTheme
$script:BrushCache = @{}

function Get-ThemeBrush([string]$key) {
    $cacheKey = $script:ThemeName + '|' + $key
    if (-not $script:BrushCache.ContainsKey($cacheKey)) {
        $value = [string]$script:Themes[$script:ThemeName][$key]
        if (-not $value) { return [System.Windows.Media.Brushes]::Transparent }
        $converter = New-Object System.Windows.Media.BrushConverter
        $script:BrushCache[$cacheKey] = $converter.ConvertFromString($value)
    }
    return $script:BrushCache[$cacheKey]
}

# Cards outlive theme switches, so every colour a card paints is recorded with the theme key
# it came from. A switch repaints those elements instead of rebuilding 600+ cards, which
# takes seconds. The brushes cannot simply be recoloured: WPF freezes a brush once text
# rendering has used it.
$script:ThemeRefs = New-Object System.Collections.ArrayList

function Set-CardColor($element, [string]$property, [string]$key) {
    $element.$property = Get-ThemeBrush $key
    [void]$script:ThemeRefs.Add(@{ Element = $element; Property = $property; Key = $key })
}

function Update-CardColors {
    foreach ($ref in $script:ThemeRefs) {
        $element = $ref.Element
        $property = [string]$ref.Property
        try { $element.$property = Get-ThemeBrush $ref.Key } catch { }
    }
}

# ---------------------------------------------------------------- XAML ------

$script:Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework"
        Title="HYP Tweaks" Width="1280" Height="830" MinWidth="1040" MinHeight="640"
        WindowStyle="None" WindowStartupLocation="CenterScreen"
        Background="{DynamicResource CBg}" Foreground="{DynamicResource CText}"
        FontFamily="Segoe UI" TextOptions.TextFormattingMode="Display">

    <shell:WindowChrome.WindowChrome>
        <shell:WindowChrome CaptionHeight="0" ResizeBorderThickness="6"
                            GlassFrameThickness="0" CornerRadius="0"
                            UseAeroCaptionButtons="False" />
    </shell:WindowChrome.WindowChrome>

    <Window.Resources>

        <Style x:Key="WinBtn" TargetType="Button">
            <Setter Property="Width" Value="46" />
            <Setter Property="Height" Value="34" />
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="FontSize" Value="12" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="5">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="WinClose" TargetType="Button" BasedOn="{StaticResource WinBtn}">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="5">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#C0392B" />
                                <Setter Property="Foreground" Value="#FFFFFF" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="Btn" TargetType="Button">
            <Setter Property="Foreground" Value="{DynamicResource CText}" />
            <Setter Property="Background" Value="{DynamicResource CBtn}" />
            <Setter Property="FontSize" Value="12" />
            <Setter Property="Padding" Value="14,8" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnPressed}" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Opacity" Value="0.4" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="BtnPrimary" TargetType="Button">
            <Setter Property="Foreground" Value="{DynamicResource CAccentText}" />
            <Setter Property="Background" Value="{DynamicResource CAccent}" />
            <Setter Property="FontSize" Value="12" />
            <Setter Property="FontWeight" Value="SemiBold" />
            <Setter Property="Padding" Value="18,9" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentHover}" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentPressed}" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Opacity" Value="0.35" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="Ghost" TargetType="Button">
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="FontSize" Value="12" />
            <Setter Property="Padding" Value="10,7" />
            <Setter Property="HorizontalContentAlignment" Value="Left" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                              VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtn}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Opacity" Value="0.4" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="Chip" TargetType="CheckBox">
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="FontSize" Value="11" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Border x:Name="bd" CornerRadius="6" Background="{DynamicResource CBtn}" Padding="9,5"
                                BorderThickness="1" BorderBrush="{DynamicResource CCardBorder}">
                            <StackPanel Orientation="Horizontal">
                                <Border x:Name="box" Width="11" Height="11" CornerRadius="3" BorderThickness="1"
                                        BorderBrush="{DynamicResource CThumbOff}" Background="Transparent"
                                        VerticalAlignment="Center" Margin="0,0,7,0" />
                                <ContentPresenter VerticalAlignment="Center" />
                            </StackPanel>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentSoft}" />
                                <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource CAccentBorder}" />
                                <Setter TargetName="box" Property="Background" Value="{DynamicResource CAccent}" />
                                <Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource CAccent}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="NavItem" TargetType="ListBoxItem">
            <Setter Property="Height" Value="40" />
            <Setter Property="Margin" Value="0,2,0,2" />
            <Setter Property="HorizontalAlignment" Value="Stretch" />
            <Setter Property="HorizontalContentAlignment" Value="Stretch" />
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets" />
            <Setter Property="FontSize" Value="17" />
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListBoxItem">
                        <Border x:Name="bd" Background="Transparent" CornerRadius="9"
                                BorderThickness="1" BorderBrush="Transparent">
                            <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentSoft}" />
                                <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource CAccentBorder}" />
                                <Setter Property="Foreground" Value="{DynamicResource CAccent}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="RailBtn" TargetType="Button">
            <Setter Property="Height" Value="40" />
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets" />
            <Setter Property="FontSize" Value="17" />
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="HorizontalAlignment" Value="Stretch" />
            <Setter Property="HorizontalContentAlignment" Value="Stretch" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="9"
                                BorderThickness="1" BorderBrush="Transparent">
                            <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                            <Trigger Property="Tag" Value="on">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentSoft}" />
                                <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource CAccentBorder}" />
                                <Setter Property="Foreground" Value="{DynamicResource CAccent}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="IconBtn" TargetType="Button">
            <Setter Property="Width" Value="34" />
            <Setter Property="Height" Value="32" />
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets" />
            <Setter Property="FontSize" Value="14" />
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Background" Value="{DynamicResource CBtn}" />
            <Setter Property="BorderBrush" Value="{DynamicResource CCardBorder}" />
            <Setter Property="BorderThickness" Value="1" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnPressed}" />
                            </Trigger>
                            <Trigger Property="Tag" Value="on">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CAccentSoft}" />
                                <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource CAccentBorder}" />
                                <Setter Property="Foreground" Value="{DynamicResource CAccent}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="CardBtn" TargetType="Button">
            <Setter Property="Width" Value="27" />
            <Setter Property="Height" Value="27" />
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets" />
            <Setter Property="FontSize" Value="11" />
            <Setter Property="Foreground" Value="{DynamicResource CTextSoft}" />
            <Setter Property="Background" Value="{DynamicResource CBtn}" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnHover}" />
                                <Setter Property="Foreground" Value="{DynamicResource CText}" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CBtnPressed}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="Switch" TargetType="ToggleButton">
            <Setter Property="Width" Value="44" />
            <Setter Property="Height" Value="24" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ToggleButton">
                        <Grid>
                            <Border x:Name="track" CornerRadius="12" Background="{DynamicResource CTrackOff}"
                                    BorderThickness="1" BorderBrush="{DynamicResource CTrackOffBorder}" />
                            <Border x:Name="thumb" Width="17" Height="17" CornerRadius="9"
                                    Background="{DynamicResource CThumbOff}" HorizontalAlignment="Left"
                                    Margin="3,0,0,0" />
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="track" Property="Background" Value="{DynamicResource CTrackOn}" />
                                <Setter TargetName="track" Property="BorderBrush" Value="{DynamicResource CTrackOnBorder}" />
                                <Setter TargetName="thumb" Property="Background" Value="{DynamicResource CAccent}" />
                                <Setter TargetName="thumb" Property="HorizontalAlignment" Value="Right" />
                                <Setter TargetName="thumb" Property="Margin" Value="0,0,3,0" />
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="track" Property="BorderBrush" Value="{DynamicResource CCardHover}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ScrollBar">
            <Setter Property="Width" Value="8" />
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Track x:Name="PART_Track" Orientation="Vertical" IsDirectionReversed="True">
                            <Track.Thumb>
                                <Thumb>
                                    <Thumb.Template>
                                        <ControlTemplate TargetType="Thumb">
                                            <Border CornerRadius="4" Background="{DynamicResource CScrollThumb}" />
                                        </ControlTemplate>
                                    </Thumb.Template>
                                </Thumb>
                            </Track.Thumb>
                        </Track>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="ThemeCard" TargetType="Button">
            <Setter Property="Background" Value="{DynamicResource CCard}" />
            <Setter Property="BorderBrush" Value="{DynamicResource CCardBorder}" />
            <Setter Property="BorderThickness" Value="1" />
            <Setter Property="Padding" Value="14,11,14,11" />
            <Setter Property="Margin" Value="0,0,0,8" />
            <Setter Property="HorizontalContentAlignment" Value="Stretch" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" CornerRadius="8" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="{DynamicResource CCardHover}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ProgressBar">
            <Setter Property="Background" Value="{DynamicResource CCard}" />
            <Setter Property="Foreground" Value="{DynamicResource CAccent}" />
            <Setter Property="BorderThickness" Value="0" />
        </Style>

    </Window.Resources>

    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="58" />
            <RowDefinition Height="*" />
            <RowDefinition Height="70" />
        </Grid.RowDefinitions>

        <!-- header -->
        <Border Grid.Row="0" Background="{DynamicResource CHeader}"
                BorderBrush="{DynamicResource CDivider}" BorderThickness="0,0,0,1">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>

                <StackPanel x:Name="DragArea" Orientation="Horizontal" VerticalAlignment="Center"
                            Margin="18,0,0,0" Background="Transparent">
                    <Border x:Name="BrandIconFrame" Width="26" Height="26" CornerRadius="7"
                            Background="{DynamicResource CAccentSoft}"
                            BorderBrush="{DynamicResource CAccentBorder}" BorderThickness="1" Margin="0,0,10,0">
                        <Image x:Name="BrandIcon" Stretch="Uniform" RenderOptions.BitmapScalingMode="HighQuality" />
                    </Border>
                    <TextBlock Text="HYP TWEAKS" FontSize="12.5" FontWeight="Bold" Foreground="{DynamicResource CText}"
                               VerticalAlignment="Center" />
                    <Border Background="{DynamicResource CCard}" CornerRadius="5" Padding="6,2" Margin="10,0,0,0"
                            BorderBrush="{DynamicResource CCardBorder}" BorderThickness="1" VerticalAlignment="Center">
                        <TextBlock x:Name="VersionText" Text="v1.0" FontSize="10" Foreground="{DynamicResource CTextDim}" />
                    </Border>
                    <Border x:Name="AdminBadge" Background="{DynamicResource CWarnBg}"
                            BorderBrush="{DynamicResource CWarnBorder}" BorderThickness="1"
                            CornerRadius="7" Padding="9,3" Margin="14,0,0,0" VerticalAlignment="Center">
                        <StackPanel Orientation="Horizontal">
                            <Ellipse x:Name="AdminDot" Width="6" Height="6" Fill="{DynamicResource CWarn}"
                                     VerticalAlignment="Center" Margin="0,0,6,0" />
                            <TextBlock x:Name="AdminBadgeText" Text="USER MODE" FontSize="9.5" FontWeight="SemiBold"
                                       Foreground="{DynamicResource CWarn}" />
                        </StackPanel>
                    </Border>
                    <Border x:Name="DiscordBadge" Background="{DynamicResource CAccentSoft}"
                            BorderBrush="{DynamicResource CAccentBorder}" BorderThickness="1"
                            CornerRadius="7" Padding="9,3" Margin="8,0,0,0" VerticalAlignment="Center"
                            Visibility="Collapsed">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="&#xE8FA;" FontFamily="Segoe MDL2 Assets" FontSize="9.5"
                                       Foreground="{DynamicResource CAccent}" VerticalAlignment="Center" Margin="0,0,5,0" />
                            <TextBlock x:Name="DiscordNameText" Text="" FontSize="9.5" FontWeight="SemiBold"
                                       Foreground="{DynamicResource CText}" VerticalAlignment="Center" />
                        </StackPanel>
                    </Border>
                    <Border Background="{DynamicResource CAccentSoft}" BorderBrush="{DynamicResource CAccentBorder}"
                            BorderThickness="1" CornerRadius="7" Padding="9,3" Margin="8,0,0,0"
                            VerticalAlignment="Center">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock x:Name="ProTitle" Text="FREE EDITION" FontSize="9.5" FontWeight="SemiBold"
                                       Foreground="{DynamicResource CAccent}" VerticalAlignment="Center" />
                            <TextBlock x:Name="ProText" Text="0 of 20 tweaks applied." FontSize="9.5"
                                       Foreground="{DynamicResource CTextSoft}" Margin="7,0,0,0"
                                       VerticalAlignment="Center" />
                            <Button x:Name="BtnPro" Style="{StaticResource Ghost}" Content="Get Pro" FontSize="10"
                                    Padding="4,0,0,0" Margin="4,0,0,0" Foreground="{DynamicResource CAccent}"
                                    VerticalAlignment="Center" />
                        </StackPanel>
                    </Border>
                </StackPanel>

                <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="0,0,8,0">
                    <Button x:Name="BtnMin" Content="&#8212;" Style="{StaticResource WinBtn}" />
                    <Button x:Name="BtnMax" Content="&#9633;" Style="{StaticResource WinBtn}" />
                    <Button x:Name="BtnClose" Content="&#10005;" Style="{StaticResource WinClose}" />
                </StackPanel>
            </Grid>
        </Border>

        <!-- body -->
        <Grid Grid.Row="1">
            <Grid.ColumnDefinitions>
                <ColumnDefinition x:Name="NavCol" Width="56" />
                <ColumnDefinition Width="*" />
            </Grid.ColumnDefinitions>

            <!-- icon rail -->
            <Border x:Name="NavRail" Grid.Column="0" Grid.ColumnSpan="2" Panel.ZIndex="1"
                    Width="56" HorizontalAlignment="Left" VerticalAlignment="Stretch"
                    ClipToBounds="True" Background="{DynamicResource CHeader}"
                    BorderBrush="{DynamicResource CDivider}" BorderThickness="0,0,1,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="Auto" />
                    </Grid.RowDefinitions>
                    <ListBox x:Name="NavList" Background="Transparent" BorderThickness="0" Margin="0,12,0,0"
                             ItemContainerStyle="{StaticResource NavItem}"
                             ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                             ScrollViewer.VerticalScrollBarVisibility="Auto" />
                    <Button x:Name="BtnNavSettings" Grid.Row="1" Style="{StaticResource RailBtn}"
                            Content="&#xE115;" ToolTip="Settings" Margin="0,0,0,14" />
                </Grid>
            </Border>

            <Grid Grid.Column="1">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto" />
                    <RowDefinition Height="Auto" />
                    <RowDefinition Height="*" />
                    <RowDefinition Height="Auto" />
                </Grid.RowDefinitions>

                <!-- page header -->
                <Grid Grid.Row="0" Margin="24,18,24,14">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*" />
                        <ColumnDefinition Width="Auto" />
                    </Grid.ColumnDefinitions>

                    <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                        <TextBlock x:Name="CategoryTitle" Text="All tweaks" FontSize="23" FontWeight="Bold"
                                   Foreground="{DynamicResource CText}" TextTrimming="CharacterEllipsis" />
                        <TextBlock x:Name="CategorySub" Text="" FontSize="11.5" TextWrapping="Wrap"
                                   Foreground="{DynamicResource CTextSoft}" Margin="0,4,0,0" MaxWidth="640"
                                   HorizontalAlignment="Left" />
                        <WrapPanel x:Name="HardwareTabs" Orientation="Horizontal" Margin="0,10,0,0"
                                   Visibility="Collapsed" />
                        <Border x:Name="HardwareSpecs" Visibility="Collapsed" HorizontalAlignment="Left"
                                Background="{DynamicResource CCard}" BorderBrush="{DynamicResource CCardBorder}"
                                BorderThickness="1" CornerRadius="10" Padding="14,10,6,11" Margin="0,12,0,0">
                            <WrapPanel x:Name="HardwareSpecsPanel" Orientation="Horizontal" />
                        </Border>
                    </StackPanel>

                    <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Top">
                        <Border x:Name="ActiveBadge" Background="{DynamicResource CAccentSoft}"
                                BorderBrush="{DynamicResource CAccentBorder}" BorderThickness="1"
                                CornerRadius="7" Padding="9,4" Margin="0,0,10,0" VerticalAlignment="Center">
                            <StackPanel Orientation="Horizontal">
                                <Ellipse Width="6" Height="6" Fill="{DynamicResource CAccent}"
                                         VerticalAlignment="Center" Margin="0,0,6,0" />
                                <TextBlock x:Name="ActiveText" Text="0 ACTIVE" FontSize="9.5" FontWeight="SemiBold"
                                           Foreground="{DynamicResource CAccent}" />
                            </StackPanel>
                        </Border>
                        <Border x:Name="SearchShell" Width="214" Background="{DynamicResource CInput}"
                                BorderBrush="{DynamicResource CCardBorder}" BorderThickness="1"
                                CornerRadius="8" Padding="10,0" VerticalAlignment="Center">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="Auto" />
                                    <ColumnDefinition Width="*" />
                                </Grid.ColumnDefinitions>
                                <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" FontSize="12"
                                           Foreground="{DynamicResource CTextDim}" VerticalAlignment="Center"
                                           Margin="0,0,7,0" />
                                <Grid Grid.Column="1">
                                    <TextBlock x:Name="SearchPlaceholder" Text="Search tweaks..." FontSize="12"
                                               Foreground="{DynamicResource CTextDim}" VerticalAlignment="Center"
                                               IsHitTestVisible="False" />
                                    <TextBox x:Name="SearchBox" Background="Transparent" BorderThickness="0"
                                             Foreground="{DynamicResource CText}" FontSize="12"
                                             CaretBrush="{DynamicResource CAccent}" VerticalContentAlignment="Center"
                                             Height="30" Padding="0" />
                                </Grid>
                            </Grid>
                        </Border>
                        <Button x:Name="BtnFilters" Style="{StaticResource IconBtn}" Content="&#xE71C;"
                                ToolTip="Filters and tools" Margin="8,0,0,0" />
                    </StackPanel>
                </Grid>

                <!-- filters and tools -->
                <Border x:Name="ToolsPanel" Grid.Row="1" Visibility="Collapsed"
                        Background="{DynamicResource CCard}" BorderBrush="{DynamicResource CCardBorder}"
                        BorderThickness="1" CornerRadius="10" Margin="24,0,24,14" Padding="14,12,14,8">
                    <StackPanel>
                        <StackPanel Orientation="Horizontal" Margin="0,0,0,6">
                            <TextBlock Text="FILTER" Width="70" FontSize="10" FontWeight="SemiBold"
                                       Foreground="{DynamicResource CTextDim}" VerticalAlignment="Center" />
                            <WrapPanel>
                                <CheckBox x:Name="ChkHideRisky" Style="{StaticResource Chip}" Content="Hide high risk" />
                                <Button x:Name="BtnSelectAll" Style="{StaticResource Ghost}" Content="Select all" Margin="8,0,0,0" />
                                <Button x:Name="BtnSelectNone" Style="{StaticResource Ghost}" Content="Clear" Margin="2,0,0,0" />
                            </WrapPanel>
                        </StackPanel>
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="TOOLS" Width="70" FontSize="10" FontWeight="SemiBold"
                                       Foreground="{DynamicResource CTextDim}" VerticalAlignment="Center" />
                            <WrapPanel>
                                <Button x:Name="BtnProcess" Style="{StaticResource Ghost}" Content="Process priority" Margin="0,0,4,0" />
                                <Button x:Name="BtnRestore" Style="{StaticResource Ghost}" Content="Restore point" Margin="0,0,4,0" />
                                <Button x:Name="BtnRelaunch" Style="{StaticResource Ghost}"
                                        Content="Relaunch as administrator" Foreground="{DynamicResource CWarn}"
                                        Visibility="Collapsed" />
                            </WrapPanel>
                        </StackPanel>
                    </StackPanel>
                </Border>

                <Grid Grid.Row="2">
                    <ScrollViewer x:Name="CardsScroll" VerticalScrollBarVisibility="Auto"
                                  HorizontalScrollBarVisibility="Disabled" Padding="24,0,12,0">
                        <UniformGrid x:Name="CardsPanel" Columns="3" />
                    </ScrollViewer>
                    <ScrollViewer x:Name="SettingsScroll" Visibility="Collapsed" VerticalScrollBarVisibility="Auto"
                                  HorizontalScrollBarVisibility="Disabled" Padding="24,0,24,12">
                        <StackPanel x:Name="SettingsPanel" MaxWidth="820" HorizontalAlignment="Left" />
                    </ScrollViewer>
                </Grid>

                <Border x:Name="LogPanel" Grid.Row="3" Height="170" Visibility="Collapsed"
                        Background="{DynamicResource CLogBg}" BorderBrush="{DynamicResource CDivider}"
                        BorderThickness="0,1,0,0">
                    <Grid Margin="16,10,16,10">
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto" />
                            <RowDefinition Height="*" />
                        </Grid.RowDefinitions>
                        <TextBlock Text="ACTIVITY LOG" FontSize="10" Foreground="{DynamicResource CTextDim}"
                                   FontWeight="SemiBold" />
                        <Button x:Name="BtnClearLog" Style="{StaticResource Ghost}" Content="clear" FontSize="10"
                                Padding="6,2" HorizontalAlignment="Right" />
                        <TextBox x:Name="LogBox" Grid.Row="1" Background="Transparent" BorderThickness="0"
                                 Foreground="{DynamicResource CTextSoft}" FontFamily="Consolas" FontSize="11"
                                 IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                                 Margin="0,6,0,0" />
                    </Grid>
                </Border>
            </Grid>
            <!-- Covers the whole body while the cards warm up: the catalogue is
                 neither visible nor clickable until the loading screen closes. -->
            <Border x:Name="LoadingOverlay" Grid.Column="0" Grid.ColumnSpan="2" Panel.ZIndex="2"
                    Background="{DynamicResource CBg}">
                <StackPanel HorizontalAlignment="Center" VerticalAlignment="Center" Width="430">
                    <TextBlock Text="HYP TWEAKS" FontSize="10" FontWeight="SemiBold"
                               HorizontalAlignment="Center" Foreground="{DynamicResource CAccent}" />
                    <TextBlock Text="Preparing tweaks" FontSize="17" FontWeight="SemiBold"
                               HorizontalAlignment="Center" Margin="0,10,0,0"
                               Foreground="{DynamicResource CText}" />
                    <TextBlock x:Name="LoadingText" Text="Building every tab once so switching is instant."
                               FontSize="11.5" HorizontalAlignment="Center" TextAlignment="Center"
                               TextWrapping="Wrap" Margin="0,6,0,0" Foreground="{DynamicResource CTextSoft}" />
                    <Border Height="4" Width="320" HorizontalAlignment="Center" Margin="0,18,0,0"
                            CornerRadius="2" Background="{DynamicResource CDivider}">
                        <Border x:Name="LoadingBar" HorizontalAlignment="Left" Width="0"
                                CornerRadius="2" Background="{DynamicResource CAccent}" />
                    </Border>
                    <TextBlock x:Name="LoadingStatus" Text="Starting..." FontSize="10.5"
                               HorizontalAlignment="Center" Margin="0,10,0,0"
                               Foreground="{DynamicResource CTextDim}" />
                    <Border Margin="0,26,0,0" Padding="16,13,16,15" CornerRadius="10"
                            Background="{DynamicResource CCard}" BorderBrush="{DynamicResource CCardBorder}"
                            BorderThickness="1">
                        <StackPanel>
                            <StackPanel Orientation="Horizontal" Margin="0,0,0,7">
                                <TextBlock Text="&#xE82E;" FontFamily="Segoe MDL2 Assets" FontSize="11"
                                           Foreground="{DynamicResource CAccent}" VerticalAlignment="Center"
                                           Margin="0,0,7,0" />
                                <TextBlock x:Name="FactKind" Text="DID YOU KNOW" FontSize="9.5"
                                           FontWeight="SemiBold" Foreground="{DynamicResource CAccent}"
                                           VerticalAlignment="Center" />
                            </StackPanel>
                            <TextBlock x:Name="FactText" FontSize="12" TextWrapping="Wrap"
                                       LineHeight="18" Foreground="{DynamicResource CTextSoft}"
                                       Text="Windows keeps a copy of recently read files in RAM, so the second launch of an app is usually faster than the first." />
                        </StackPanel>
                    </Border>
                </StackPanel>
            </Border>
        </Grid>

        <!-- footer -->
        <Border Grid.Row="2" Background="{DynamicResource CHeader}"
                BorderBrush="{DynamicResource CDivider}" BorderThickness="0,1,0,0">
            <Grid Margin="24,0">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>
                <StackPanel VerticalAlignment="Center">
                    <TextBlock x:Name="StatusText" Text="Ready" FontSize="12"
                               Foreground="{DynamicResource CTextSoft}" />
                    <ProgressBar x:Name="Progress" Height="3" Width="300" HorizontalAlignment="Left"
                                 Margin="0,8,0,0" Value="0" Maximum="1" Visibility="Collapsed" />
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                    <Button x:Name="BtnRevertAll" Style="{StaticResource Ghost}" Content="Revert all" Margin="0,0,8,0" />
                    <Button x:Name="BtnLog" Style="{StaticResource Btn}" Content="Log" Margin="0,0,8,0" />
                    <Button x:Name="BtnPreview" Style="{StaticResource Btn}" Content="Preview" Margin="0,0,8,0" IsEnabled="False" />
                    <Button x:Name="BtnApply" Style="{StaticResource BtnPrimary}" Content="Apply changes" IsEnabled="False" />
                </StackPanel>
            </Grid>
        </Border>
    </Grid>
</Window>
'@

$script:Window = [System.Windows.Markup.XamlReader]::Parse($script:Xaml)
if (-not $script:Window) { throw 'Could not build the HYP Tweaks window.' }

$script:Window.Title = 'HYP Tweaks'
$script:Window.FontFamily = $script:AppFont
$iconPath = Join-Path $PSScriptRoot 'HYP Tweaks.ico'
if (-not (Test-Path $iconPath)) { $iconPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'HYP Tweaks.ico' }
if (Test-Path $iconPath) {
    try {
        $decoder = [System.Windows.Media.Imaging.BitmapDecoder]::Create([Uri]$iconPath, 'PreservePixelFormat', 'OnLoad')
        $script:Window.Icon = $decoder.Frames | Sort-Object { $_.PixelWidth } -Descending | Select-Object -First 1
    } catch { }
}
$script:BrandIcon = $script:Window.FindName('BrandIcon')
$script:BrandIconFrame = $script:Window.FindName('BrandIconFrame')
$script:DefaultBrandImage = $script:Window.Icon
if ($script:BrandIcon -and $script:Window.Icon) { $script:BrandIcon.Source = $script:Window.Icon }

# The Vice City themes swap the mark for the sunset tile in app\brand-vice.png: the
# plate is cropped square around the H so the glyph sits dead centre, with the rounded
# corners cut out so it drops onto the header without a coloured ring around it.
$script:ViceBrandImage = $null
function Get-ViceBrandImage {
    if ($script:ViceBrandImage) { return $script:ViceBrandImage }
    $path = Join-Path $PSScriptRoot 'brand-vice.png'
    if (-not (Test-Path -LiteralPath $path)) { $path = Join-Path (Split-Path $PSScriptRoot -Parent) 'brand-vice.png' }
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
        $bmp.BeginInit()
        $bmp.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $bmp.UriSource = New-Object System.Uri($path)
        $bmp.EndInit()
        try { $bmp.Freeze() } catch { }
        $script:ViceBrandImage = $bmp
    }
    catch { }
    return $script:ViceBrandImage
}

function Update-BrandIcon {
    $vice = ($script:ThemeName -like 'Vice City*')
    $image = $script:DefaultBrandImage
    if ($vice) {
        $viceImage = Get-ViceBrandImage
        if ($viceImage) { $image = $viceImage }
    }
    if ($script:BrandIcon -and $image) { $script:BrandIcon.Source = $image }
    if ($script:Window -and $image) { $script:Window.Icon = $image }
    if ($script:BrandIconFrame) {
        # The Vice City tile has its own rounded corners and colour, so the badge behind
        # it is cleared; every other theme keeps the accent soft badge.
        if ($vice -and $script:ViceBrandImage) {
            $script:BrandIconFrame.Background = [System.Windows.Media.Brushes]::Transparent
            $script:BrandIconFrame.BorderThickness = [System.Windows.Thickness]::new(0)
        }
        else {
            $script:BrandIconFrame.Background = Get-ThemeBrush 'AccentSoft'
            $script:BrandIconFrame.BorderBrush = Get-ThemeBrush 'AccentBorder'
            $script:BrandIconFrame.BorderThickness = [System.Windows.Thickness]::new(1)
        }
    }
}

function C([string]$name) { return $script:Window.FindName($name) }

$script:NavList            = C 'NavList'
$script:NavCol             = C 'NavCol'
$script:NavRail            = C 'NavRail'
$script:SearchBox          = C 'SearchBox'
$script:SearchPlaceholder  = C 'SearchPlaceholder'
$script:CardsPanel         = C 'CardsPanel'
$script:CardsScroll        = C 'CardsScroll'
$script:LoadingOverlay     = C 'LoadingOverlay'
$script:LoadingBar         = C 'LoadingBar'
$script:LoadingStatus      = C 'LoadingStatus'
$script:LoadingText        = C 'LoadingText'
$script:FactKind           = C 'FactKind'
$script:FactText           = C 'FactText'
$script:CategoryTitle      = C 'CategoryTitle'
$script:CategorySub        = C 'CategorySub'
$script:HardwareTabs       = C 'HardwareTabs'
$script:HardwareSpecs      = C 'HardwareSpecs'
$script:HardwareSpecsPanel = C 'HardwareSpecsPanel'
$script:ChkHideRisky       = C 'ChkHideRisky'
$script:LogPanel           = C 'LogPanel'
$script:LogBox             = C 'LogBox'
$script:StatusText         = C 'StatusText'
$script:Progress           = C 'Progress'
$script:BtnApply           = C 'BtnApply'
$script:AdminBadge         = C 'AdminBadge'
$script:AdminBadgeText     = C 'AdminBadgeText'
$script:AdminDot           = C 'AdminDot'
$script:BtnRelaunch        = C 'BtnRelaunch'
$script:VersionText        = C 'VersionText'
$script:DragArea           = C 'DragArea'
$script:BtnMin             = C 'BtnMin'
$script:BtnMax             = C 'BtnMax'
$script:BtnClose           = C 'BtnClose'
$script:BtnSelectAll       = C 'BtnSelectAll'
$script:BtnSelectNone      = C 'BtnSelectNone'
$script:BtnPreview        = C 'BtnPreview'
$script:BtnProcess         = C 'BtnProcess'
$script:BtnRestore         = C 'BtnRestore'
$script:BtnRevertAll       = C 'BtnRevertAll'
$script:BtnLog             = C 'BtnLog'
$script:BtnClearLog        = C 'BtnClearLog'
$script:ProTitle           = C 'ProTitle'
$script:ProText            = C 'ProText'
$script:DiscordBadge       = C 'DiscordBadge'
$script:DiscordNameText    = C 'DiscordNameText'
$script:BtnNavSettings     = C 'BtnNavSettings'
$script:BtnFilters         = C 'BtnFilters'
$script:SearchShell        = C 'SearchShell'
$script:ActiveBadge        = C 'ActiveBadge'
$script:ActiveText         = C 'ActiveText'
$script:ToolsPanel         = C 'ToolsPanel'
$script:SettingsScroll     = C 'SettingsScroll'
$script:SettingsPanel      = C 'SettingsPanel'
$script:BtnPro             = C 'BtnPro'

$script:VersionText.Text = 'v' + $script:AppVersion

# ------------------------------------------------------------------ state ----

$script:TweakById    = @{}
$script:State        = Get-AppState
$script:Pending      = [ordered]@{}
$script:CurrentCat   = 'All'
$script:CurrentGroup = 'All'
$script:Search       = ''
$script:HideRisky    = $false
$script:IsAdmin      = Test-IsAdmin
# card object -> @{ Card; Label; Switch }, filled by New-TweakCard. Keyed by the
# card itself so a rebuild in a new palette never touches the live card's entry.
$script:CardParts    = @{}
$script:BatchActive  = $false
$script:BatchPS      = $null
$script:BatchHandle  = $null
$script:BatchKind    = 'apply'
$script:Queue        = $null
$script:StatusContext = $null
$script:UiInitialized = $false
$script:SuppressNavEvent = $false
$script:BuildSynchronous = $false
$script:BuildQueue   = @()
$script:BuildIndex   = 0
$script:ActiveCount  = -1

foreach ($tweak in $script:Tweaks) {
    if ($script:TweakById.ContainsKey($tweak.Id)) { throw "Duplicate tweak id: $($tweak.Id)" }
    $script:TweakById[$tweak.Id] = $tweak
}

$script:LogSink = { param($line, $level) Add-LogLine $line }

function Add-LogLine([string]$text) {
    try {
        $script:LogBox.AppendText($text + "`r`n")
        $script:LogBox.ScrollToEnd()
    }
    catch { }
}

# ----------------------------------------------------------------- theme -----

function Update-AdminBadge {
    if ($script:IsAdmin) {
        $script:AdminBadge.Background = Get-ThemeBrush 'OkBg'
        $script:AdminBadge.BorderBrush = Get-ThemeBrush 'AccentBorder'
        $script:AdminBadgeText.Foreground = Get-ThemeBrush 'Ok'
        $script:AdminDot.Fill = Get-ThemeBrush 'Ok'
        $script:AdminBadgeText.Text = 'ADMINISTRATOR'
    }
    else {
        $script:AdminBadge.Background = Get-ThemeBrush 'WarnBg'
        $script:AdminBadge.BorderBrush = Get-ThemeBrush 'WarnBorder'
        $script:AdminBadgeText.Foreground = Get-ThemeBrush 'Warn'
        $script:AdminDot.Fill = Get-ThemeBrush 'Warn'
        $script:AdminBadgeText.Text = 'USER MODE'
    }
}

function Update-DiscordBadge {
    try {
        $name = ''
        if (Get-Command Get-DiscordSession -ErrorAction SilentlyContinue) {
            $s = Get-DiscordSession
            if ($s -and $s.username) { $name = [string]$s.username }
        }
        if ($name) {
            $script:DiscordNameText.Text = $name
            $script:DiscordBadge.Visibility = 'Visible'
        }
        else {
            $script:DiscordBadge.Visibility = 'Collapsed'
        }
    }
    catch { }
}
function Show-UpgradeDialog {
    $message = "HYP Tweaks Pro has no apply limit.`n`nThis free build allows {0} applied tweaks in total and {1} are used.`n`nPro is a separate build." -f $script:FreeApplyLimit, (Get-UsedTweaks).Count
    Write-AppLog 'Free apply limit reached - upgrade prompt shown.' 'Warn'
    [System.Windows.MessageBox]::Show($message, 'HYP Tweaks', 'OK', 'Information') | Out-Null
}

function Update-EditionPanel {
    if (Test-ProBuild) {
        $script:ProTitle.Text = 'PRO EDITION'
        $script:ProText.Text = 'No apply limit.'
        $script:BtnPro.Visibility = 'Collapsed'
        return
    }
    Reset-UsageCache
    $used = (Get-UsedTweaks).Count
    $left = [Math]::Max(0, $script:FreeApplyLimit - $used)
    $script:ProTitle.Text = 'FREE EDITION'
    $script:ProText.Text = ('{0} of {1} tweaks applied. {2} left.' -f $used, $script:FreeApplyLimit, $left)
    $script:BtnPro.Visibility = 'Visible'
}

# Distinct tweaks applied so far; re-applying one the user already used costs nothing.
function Get-PendingNewApplies {
    $used = Get-UsedTweaks
    $count = 0
    foreach ($id in $script:Pending.Keys) {
        if (-not $script:Pending[$id]) { continue }
        if (-not $used.ContainsKey([string]$id)) { $count++ }
    }
    return $count
}

function Test-CanQueueApply([string]$id) {
    $remaining = Get-ApplyAllowance
    if ($remaining -lt 0) { return $true }
    if ((Get-UsedTweaks).ContainsKey($id)) { return $true }
    return ((Get-PendingNewApplies) -lt $remaining)
}

function New-BackgroundBrush($theme) {
    if (-not $theme.ContainsKey('BgGradient')) { return Get-ThemeBrush 'Bg' }
    $stops = @($theme['BgGradient'])
    $brush = New-Object System.Windows.Media.LinearGradientBrush
    $brush.StartPoint = [System.Windows.Point]::new(0, 0)
    $brush.EndPoint = [System.Windows.Point]::new(0, 1)
    for ($i = 0; $i -lt $stops.Count; $i++) {
        $offset = if ($stops.Count -le 1) { 0 } else { $i / ($stops.Count - 1) }
        $color = [System.Windows.Media.ColorConverter]::ConvertFromString($stops[$i])
        $brush.GradientStops.Add([System.Windows.Media.GradientStop]::new($color, $offset))
    }
    try { $brush.Freeze() } catch { }
    return $brush
}

function Apply-Theme([string]$name) {
    if (-not $script:Themes.ContainsKey($name)) { $name = 'Dark' }
    $script:ThemeName = $name
    $theme = $script:Themes[$name]
    foreach ($key in @($theme.Keys)) {
        if ($key -eq 'BgGradient') { continue }
        $script:Window.Resources['C' + $key] = Get-ThemeBrush $key
    }
    $script:Window.Background = (New-BackgroundBrush $theme)
    Update-AdminBadge
    Update-ThemeChoices
    Update-BrandIcon
}

# ---------------------------------------------------------------- settings ---

$script:ActiveTab = 'tweaks'

function Update-ThemeChoices {
    if (-not $script:SettingsPanel) { return }
    $script:SettingsPanel.Children.Clear()

    # ---- account (Discord) ----
    $accTitle = New-Object System.Windows.Controls.TextBlock
    $accTitle.Text = 'Account'
    $accTitle.FontSize = 16
    $accTitle.FontWeight = [System.Windows.FontWeights]::SemiBold
    $accTitle.Foreground = Get-ThemeBrush 'Text'
    [void]$script:SettingsPanel.Children.Add($accTitle)

    $accSub = New-Object System.Windows.Controls.TextBlock
    $accSub.Text = 'Your Discord login and plan. The app requires an active HYP TWEAKS server membership.'
    $accSub.FontSize = 11.5
    $accSub.TextWrapping = 'Wrap'
    $accSub.MaxWidth = 640
    $accSub.Foreground = Get-ThemeBrush 'TextSoft'
    $accSub.Margin = [System.Windows.Thickness]::new(0, 5, 0, 12)
    [void]$script:SettingsPanel.Children.Add($accSub)

    $accCard = New-Object System.Windows.Controls.Border
    $accCard.Background = Get-ThemeBrush 'Card'
    $accCard.BorderBrush = Get-ThemeBrush 'CardBorder'
    $accCard.BorderThickness = [System.Windows.Thickness]::new(1)
    $accCard.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $accCard.Padding = [System.Windows.Thickness]::new(16, 14, 16, 14)
    $accCard.Margin = [System.Windows.Thickness]::new(0, 0, 0, 16)

    $accGrid = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition
    $c2 = New-Object System.Windows.Controls.ColumnDefinition
    $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    [void]$accGrid.ColumnDefinitions.Add($c1)
    [void]$accGrid.ColumnDefinitions.Add($c2)

    $accStack = New-Object System.Windows.Controls.StackPanel
    $nameLine = New-Object System.Windows.Controls.TextBlock
    $nameLine.FontSize = 13
    $nameLine.FontWeight = [System.Windows.FontWeights]::SemiBold
    $nameLine.Foreground = Get-ThemeBrush 'Text'
    try {
        $s = Get-DiscordSession
        $dn = if ($s -and $s.username) { [string]$s.username } else { 'Not logged in' }
        $nameLine.Text = ('Discord: ' + $dn)
    }
    catch { $nameLine.Text = 'Discord: unknown' }
    [void]$accStack.Children.Add($nameLine)

    $planLine = New-Object System.Windows.Controls.TextBlock
    $planLine.FontSize = 11.5
    $planLine.Foreground = Get-ThemeBrush 'TextSoft'
    $planLine.Margin = [System.Windows.Thickness]::new(0, 4, 0, 0)
    $plan = if (Test-ProBuild) { 'Pro' } else { 'Free' }
    $planLine.Text = ('Plan: ' + $plan)
    [void]$accStack.Children.Add($planLine)

    [System.Windows.Controls.Grid]::SetColumn($accStack, 0)
    [void]$accGrid.Children.Add($accStack)

    $logoutBtn = New-Object System.Windows.Controls.Button
    $logoutBtn.Style = $script:Window.FindResource('Btn')
    $logoutBtn.Content = 'Log out'
    $logoutBtn.VerticalAlignment = 'Center'
    $logoutBtn.Add_Click({
        try { if (Get-Command Disconnect-Discord -ErrorAction SilentlyContinue) { Disconnect-Discord } } catch { }
        try { if (Test-Path -LiteralPath $script:DiscordSessionPath) { Remove-Item -LiteralPath $script:DiscordSessionPath -Force -ErrorAction SilentlyContinue } } catch { }
        Update-DiscordBadge
        Update-ThemeChoices
    })
    [System.Windows.Controls.Grid]::SetColumn($logoutBtn, 1)
    [void]$accGrid.Children.Add($logoutBtn)

    $accCard.Child = $accGrid
    [void]$script:SettingsPanel.Children.Add($accCard)

    $title = New-Object System.Windows.Controls.TextBlock
    $title.Text = 'Theme'
    $title.FontSize = 16
    $title.FontWeight = [System.Windows.FontWeights]::SemiBold
    $title.Foreground = Get-ThemeBrush 'Text'
    [void]$script:SettingsPanel.Children.Add($title)

    $sub = New-Object System.Windows.Controls.TextBlock
    $sub.Text = 'Pick the look of the app. The choice is remembered for the next launch.'
    $sub.FontSize = 11.5
    $sub.TextWrapping = 'Wrap'
    $sub.MaxWidth = 640
    $sub.Foreground = Get-ThemeBrush 'TextSoft'
    $sub.Margin = [System.Windows.Thickness]::new(0, 5, 0, 16)
    [void]$script:SettingsPanel.Children.Add($sub)

    $notes = @{
        'Dark' = 'Near-black surfaces with a red accent.'
        'Light' = 'White cards on a pale red background.'
        'Vice City' = 'Vice City at sunset: plum, red, orange and gold behind dark plum cards with an orange accent.'
        'Vice City Light' = 'The Vice City wash in daylight: lavender, orchid and ember behind white cards, with the theme violet accent.'
    }

    foreach ($name in $script:ThemeOrder) {
        $active = ($name -eq $script:ThemeName)

        $card = New-Object System.Windows.Controls.Button
        $card.Style = $script:Window.FindResource('ThemeCard')
        $card.Background = Get-ThemeBrush 'Card'
        $card.BorderBrush = if ($active) { Get-ThemeBrush 'Accent' } else { Get-ThemeBrush 'CardBorder' }
        $card.Tag = $name
        [System.Windows.Automation.AutomationProperties]::SetName($card, ('Theme: ' + $name))
        [System.Windows.Automation.AutomationProperties]::SetAutomationId($card, ('Theme-' + $name))

        $grid = New-Object System.Windows.Controls.Grid
        $colText = New-Object System.Windows.Controls.ColumnDefinition
        $colTag = New-Object System.Windows.Controls.ColumnDefinition
        $colTag.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        [void]$grid.ColumnDefinitions.Add($colText)
        [void]$grid.ColumnDefinitions.Add($colTag)

        $texts = New-Object System.Windows.Controls.StackPanel
        $label = New-Object System.Windows.Controls.TextBlock
        $label.Text = $name
        $label.FontSize = 13
        $label.FontWeight = [System.Windows.FontWeights]::SemiBold
        $label.Foreground = if ($active) { Get-ThemeBrush 'Accent' } else { Get-ThemeBrush 'Text' }
        [void]$texts.Children.Add($label)

        $note = New-Object System.Windows.Controls.TextBlock
        $note.Text = $notes[$name]
        $note.FontSize = 11
        $note.TextWrapping = 'Wrap'
        $note.Foreground = Get-ThemeBrush 'TextDim'
        $note.Margin = [System.Windows.Thickness]::new(0, 3, 0, 0)
        [void]$texts.Children.Add($note)
        [void]$grid.Children.Add($texts)

        if ($active) {
            $tag = New-Object System.Windows.Controls.TextBlock
            $tag.Text = 'ACTIVE'
            $tag.FontSize = 9
            $tag.FontWeight = [System.Windows.FontWeights]::SemiBold
            $tag.Foreground = Get-ThemeBrush 'Accent'
            $tag.VerticalAlignment = 'Center'
            $tag.Margin = [System.Windows.Thickness]::new(12, 0, 0, 0)
            [System.Windows.Controls.Grid]::SetColumn($tag, 1)
            [void]$grid.Children.Add($tag)
        }

        $card.Content = $grid
        $card.Add_Click({ param($s, $e) Set-ThemeFromUi ([string]$s.Tag) })
        [void]$script:SettingsPanel.Children.Add($card)
    }

    # ---- updates ----
    # The same check that runs at startup, on demand, so it can be tested without a restart.
    $upTitle = New-Object System.Windows.Controls.TextBlock
    $upTitle.Text = 'Updates'
    $upTitle.FontSize = 16
    $upTitle.FontWeight = [System.Windows.FontWeights]::SemiBold
    $upTitle.Foreground = Get-ThemeBrush 'Text'
    $upTitle.Margin = [System.Windows.Thickness]::new(0, 26, 0, 0)
    [void]$script:SettingsPanel.Children.Add($upTitle)

    $upSub = New-Object System.Windows.Controls.TextBlock
    $upSub.Text = ('HYP Tweaks v{0}. The app also asks github.com once at startup, in the background.' -f $script:AppVersion)
    $upSub.FontSize = 11.5
    $upSub.TextWrapping = 'Wrap'
    $upSub.MaxWidth = 640
    $upSub.Foreground = Get-ThemeBrush 'TextSoft'
    $upSub.Margin = [System.Windows.Thickness]::new(0, 5, 0, 0)
    [void]$script:SettingsPanel.Children.Add($upSub)

    $upRow = New-Object System.Windows.Controls.StackPanel
    $upRow.Orientation = 'Horizontal'
    $upRow.Margin = [System.Windows.Thickness]::new(0, 12, 0, 0)

    $upBtn = New-Object System.Windows.Controls.Button
    $upBtn.Style = $script:Window.FindResource('BtnPrimary')
    $upBtn.Content = 'Check for updates'
    $upBtn.VerticalAlignment = 'Center'
    [System.Windows.Automation.AutomationProperties]::SetName($upBtn, 'Check for updates')
    [System.Windows.Automation.AutomationProperties]::SetAutomationId($upBtn, 'CheckForUpdates')
    $upBtn.Add_Click({ param($s, $e) Request-UpdateCheck })
    [void]$upRow.Children.Add($upBtn)

    $script:UpdateStatusText = New-Object System.Windows.Controls.TextBlock
    $script:UpdateStatusText.Text = $script:UpdateStatusMessage
    $script:UpdateStatusText.FontSize = 11.5
    $script:UpdateStatusText.TextWrapping = 'Wrap'
    $script:UpdateStatusText.MaxWidth = 460
    $script:UpdateStatusText.VerticalAlignment = 'Center'
    $script:UpdateStatusText.Foreground = Get-ThemeBrush 'TextSoft'
    $script:UpdateStatusText.Margin = [System.Windows.Thickness]::new(14, 0, 0, 0)
    [void]$upRow.Children.Add($script:UpdateStatusText)

    [void]$script:SettingsPanel.Children.Add($upRow)
}

function Set-ThemeFromUi([string]$name) {
    if (-not $script:Themes.ContainsKey($name)) { return }
    if ($name -eq $script:ThemeName -and $script:UiInitialized) { return }
    # The chrome follows the new palette through DynamicResource and the cards repaint from
    # the theme keys recorded when they were built - no card is rebuilt, so this stays fast.
    Apply-Theme $name
    Save-UiSettings
    Rebuild-Nav
    if ($script:UiInitialized) {
        Update-CardColors
        foreach ($id in @($script:Pending.Keys)) { Update-CardState ([string]$id) }
        Update-Footer
        Update-HardwareTabs
        Update-HardwareSpecs
    }
}

function Show-Tab([string]$name) {
    $settings = ($name -eq 'settings')
    $script:ActiveTab = if ($settings) { 'settings' } else { 'tweaks' }
    $script:SettingsScroll.Visibility = if ($settings) { 'Visible' } else { 'Collapsed' }
    $script:CardsScroll.Visibility = if ($settings) { 'Collapsed' } else { 'Visible' }

    $show = if ($settings) { 'Collapsed' } else { 'Visible' }
    $script:SearchShell.Visibility = $show
    $script:ActiveBadge.Visibility = $show
    $script:BtnFilters.Visibility = $show
    if ($settings) {
        $script:HardwareTabs.Visibility = 'Collapsed'
        $script:HardwareSpecs.Visibility = 'Collapsed'
    }

    $script:BtnNavSettings.Tag = if ($settings) { 'on' } else { '' }

    if ($settings) {
        $script:ToolsPanel.Visibility = 'Collapsed'
        $script:BtnFilters.Tag = ''
        $script:SuppressNavEvent = $true
        $script:NavList.SelectedItem = $null
        $script:SuppressNavEvent = $false
        $script:CategoryTitle.Text = 'Settings'
        $script:CategorySub.Text = 'Themes, updates and the look of the app.'
        Update-ThemeChoices
    }
    elseif ($script:UiInitialized) {
        Update-HeaderText
    }
}

# --------------------------------------------------------------- badges ------

function New-PillBorder([string]$bgKey, [string]$borderKey) {
    $border = New-Object System.Windows.Controls.Border
    $border.CornerRadius = [System.Windows.CornerRadius]::new(4)
    Set-CardColor $border 'Background' $bgKey
    if ($borderKey) {
        $border.BorderThickness = [System.Windows.Thickness]::new(1)
        Set-CardColor $border 'BorderBrush' $borderKey
    }
    $border.Padding = [System.Windows.Thickness]::new(6, 2, 6, 2)
    $border.Margin = [System.Windows.Thickness]::new(8, 0, 0, 0)
    $border.VerticalAlignment = 'Center'
    return $border
}

function New-Badge([string]$text, [string]$fgKey, [string]$bgKey, [string]$borderKey) {
    $border = New-PillBorder $bgKey $borderKey
    $label = New-Object System.Windows.Controls.TextBlock
    $label.Text = $text
    $label.FontSize = 9
    $label.FontWeight = [System.Windows.FontWeights]::SemiBold
    Set-CardColor $label 'Foreground' $fgKey
    $border.Child = $label
    return $border
}

# Road-sign style warning: triangle with an exclamation mark drawn as shapes.
function New-RiskBadge([string]$risk) {
    if ($risk -eq 'High') {
        $fgKey = 'RiskHighFg'; $bgKey = 'RiskHighBg'; $label = 'HIGH RISK'
    }
    else {
        $fgKey = 'RiskMedFg'; $bgKey = 'RiskMedBg'; $label = 'RISKY'
    }
    $border = New-PillBorder $bgKey $fgKey

    $row = New-Object System.Windows.Controls.StackPanel
    $row.Orientation = 'Horizontal'

    $icon = New-Object System.Windows.Controls.Canvas
    $icon.Width = 14
    $icon.Height = 13
    $icon.Margin = [System.Windows.Thickness]::new(0, 0, 6, 0)

    $triangle = New-Object System.Windows.Shapes.Polygon
    $points = New-Object System.Windows.Media.PointCollection
    $points.Add([System.Windows.Point]::new(7, 1.2))
    $points.Add([System.Windows.Point]::new(13.4, 12))
    $points.Add([System.Windows.Point]::new(0.6, 12))
    $triangle.Points = $points
    Set-CardColor $triangle 'Stroke' $fgKey
    $triangle.StrokeThickness = 1.3
    $triangle.StrokeLineJoin = [System.Windows.Media.PenLineJoin]::Round
    $triangle.Fill = [System.Windows.Media.Brushes]::Transparent
    [void]$icon.Children.Add($triangle)

    $bar = New-Object System.Windows.Shapes.Rectangle
    $bar.Width = 1.6
    $bar.Height = 4
    $bar.RadiusX = 0.8
    $bar.RadiusY = 0.8
    Set-CardColor $bar 'Fill' $fgKey
    [System.Windows.Controls.Canvas]::SetLeft($bar, 6.2)
    [System.Windows.Controls.Canvas]::SetTop($bar, 4.4)
    [void]$icon.Children.Add($bar)

    $dot = New-Object System.Windows.Shapes.Ellipse
    $dot.Width = 1.6
    $dot.Height = 1.6
    Set-CardColor $dot 'Fill' $fgKey
    [System.Windows.Controls.Canvas]::SetLeft($dot, 6.2)
    [System.Windows.Controls.Canvas]::SetTop($dot, 9.4)
    [void]$icon.Children.Add($dot)

    [void]$row.Children.Add($icon)

    $text = New-Object System.Windows.Controls.TextBlock
    $text.Text = $label
    $text.FontSize = 9
    $text.FontWeight = [System.Windows.FontWeights]::SemiBold
    Set-CardColor $text 'Foreground' $fgKey
    $text.VerticalAlignment = 'Center'
    [void]$row.Children.Add($text)

    $border.Child = $row
    return $border
}

# ----------------------------------------------------------------- cards -----

# One place that turns "pending / applied / partial / off" into label text + theme key.
function Get-StatusLook($tweak, [string]$state, [bool]$pending) {
    if ($pending) { return @{ Text = 'PENDING'; Key = 'Warn' } }
    if ($state -eq 'applied') { return @{ Text = 'ACTIVE'; Key = 'Ok' } }
    if ($state -eq 'partial') { return @{ Text = 'PARTIAL'; Key = 'Warn' } }
    return @{ Text = $(if ($tweak.Mode -eq 'run') { '' } else { 'OFF' }); Key = 'TextDim' }
}

function Get-CategoryName([string]$key) {
    $cat = $script:Categories | Where-Object { $_.Key -eq $key } | Select-Object -First 1
    if ($cat) { return [string]$cat.Name }
    return $key
}

function New-CategoryChip([string]$text) {
    $chip = New-Object System.Windows.Controls.Border
    $chip.CornerRadius = [System.Windows.CornerRadius]::new(5)
    Set-CardColor $chip 'Background' 'Btn'
    $chip.Padding = [System.Windows.Thickness]::new(7, 2, 7, 3)
    $chip.HorizontalAlignment = 'Left'
    $label = New-Object System.Windows.Controls.TextBlock
    $label.Text = $text
    $label.FontSize = 9.5
    Set-CardColor $label 'Foreground' 'TextSoft'
    $chip.Child = $label
    return $chip
}

# Sub-tabs inside a category that carries groups (Hardware: GPU / CPU / RAM /
# Storage / Peripherals). The order is the order the groups appear in the catalog.
$script:CategoryGroupCache = @{}

function Get-CategoryGroups([string]$key) {
    # The catalog does not change at runtime, so the group list is read once.
    if ($script:CategoryGroupCache.ContainsKey($key)) { return $script:CategoryGroupCache[$key] }
    $seen = @{}
    $list = @()
    foreach ($tweak in $script:Tweaks) {
        if ($tweak.Cat -ne $key) { continue }
        $group = [string]$tweak.Group
        if (-not $group) { continue }
        if ($seen.ContainsKey($group)) { continue }
        $seen[$group] = $true
        $list += $group
    }
    $script:CategoryGroupCache[$key] = $list
    return $list
}

$script:HardwareTabsSignature = ''

function Update-HardwareTabs {
    if (-not $script:HardwareTabs) { return }
    $groups = @()
    if ($script:CurrentCat -eq 'Hardware' -and $script:ActiveTab -ne 'settings') { $groups = @(Get-CategoryGroups 'Hardware') }
    if ($groups.Count -eq 0) {
        $script:HardwareTabs.Visibility = 'Collapsed'
        return
    }
    $script:HardwareTabs.Visibility = 'Visible'

    # The row only changes when the group list or the theme changes; picking a
    # sub-tab just repaints the six buttons instead of rebuilding them.
    $signature = ('{0}|{1}' -f $script:ThemeName, ((@('All') + $groups) -join ','))
    if ($signature -eq $script:HardwareTabsSignature -and $script:HardwareTabs.Children.Count -eq ($groups.Count + 1)) {
        foreach ($tab in $script:HardwareTabs.Children) {
            $selected = ([string]$tab.Tag -eq [string]$script:CurrentGroup)
            $tab.Background = Get-ThemeBrush $(if ($selected) { 'AccentSoft' } else { 'Btn' })
            $tab.BorderBrush = Get-ThemeBrush $(if ($selected) { 'AccentBorder' } else { 'CardBorder' })
            $tab.Child.Foreground = Get-ThemeBrush $(if ($selected) { 'Accent' } else { 'TextSoft' })
        }
        return
    }

    $script:HardwareTabs.Children.Clear()
    $script:HardwareTabsSignature = $signature
    foreach ($key in (@('All') + $groups)) {
        $selected = ([string]$script:CurrentGroup -eq [string]$key)
        $tab = New-Object System.Windows.Controls.Border
        $tab.CornerRadius = [System.Windows.CornerRadius]::new(7)
        $tab.BorderThickness = [System.Windows.Thickness]::new(1)
        $tab.Padding = [System.Windows.Thickness]::new(12, 5, 12, 6)
        $tab.Margin = [System.Windows.Thickness]::new(0, 0, 6, 0)
        $tab.Cursor = [System.Windows.Input.Cursors]::Hand
        $tab.Tag = [string]$key
        if ($selected) {
            $tab.Background = Get-ThemeBrush 'AccentSoft'
            $tab.BorderBrush = Get-ThemeBrush 'AccentBorder'
        }
        else {
            $tab.Background = Get-ThemeBrush 'Btn'
            $tab.BorderBrush = Get-ThemeBrush 'CardBorder'
        }
        $label = New-Object System.Windows.Controls.TextBlock
        $label.Text = [string]$key
        $label.FontSize = 11.5
        $label.FontWeight = [System.Windows.FontWeights]::SemiBold
        if ($selected) { $label.Foreground = Get-ThemeBrush 'Accent' }
        else { $label.Foreground = Get-ThemeBrush 'TextSoft' }
        $tab.Child = $label
        $tab.Add_MouseEnter({ param($s, $e) if ([string]$s.Tag -ne [string]$script:CurrentGroup) { $s.Background = Get-ThemeBrush 'BtnHover' } })
        $tab.Add_MouseLeave({ param($s, $e) if ([string]$s.Tag -ne [string]$script:CurrentGroup) { $s.Background = Get-ThemeBrush 'Btn' } })
        $tab.Add_MouseLeftButtonUp({ param($s, $e) $script:CurrentGroup = [string]$s.Tag; if ($script:UiInitialized) { Refresh-Cards } })
        [void]$script:HardwareTabs.Children.Add($tab)
    }
}

# ------------------------------------------------------- hardware specs ----

# Read once when the Hardware page is first opened, then cached for the session.
$script:HardwareSpecsCache = $null
$script:HardwareSpecsTheme = ''

function Format-Capacity([double]$bytes) {
    if ($bytes -ge 1TB) { return ('{0:N1} TB' -f ($bytes / 1TB)) }
    return ('{0:N0} GB' -f ($bytes / 1GB))
}

function Get-HardwareSpecs {
    if ($script:HardwareSpecsCache) { return $script:HardwareSpecsCache }
    $specs = New-Object System.Collections.Generic.List[object]

    try {
        $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
        if ($cpu) {
            $name = ([string]$cpu.Name) -replace '\((R|TM)\)', ''
            $name = ($name -replace '\s+', ' ').Trim()
            $value = $name
            if ($cpu.NumberOfCores -and $cpu.NumberOfLogicalProcessors) {
                $value += ('  -  {0}C / {1}T' -f $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)
            }
            $specs.Add(@{ Label = 'CPU'; Value = $value })
        }
    }
    catch { }

    try {
        $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction Stop |
            Where-Object { $_.Name -and $_.Name -notmatch 'Microsoft (Basic|Remote)' })
        if ($gpus.Count -gt 0) {
            $primary = $gpus | Where-Object { $_.Name -match 'NVIDIA|GeForce|Radeon|AMD|Arc' } | Select-Object -First 1
            if (-not $primary) { $primary = $gpus[0] }
            $specs.Add(@{ Label = 'GPU'; Value = ([string]$primary.Name).Trim() })
        }
    }
    catch { }

    try {
        $ram = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop)
        if ($ram.Count -gt 0) {
            $value = Format-Capacity (($ram | Measure-Object -Property Capacity -Sum).Sum)
            $speed = [int]$ram[0].ConfiguredClockSpeed
            if ($speed -gt 0) { $value += ('  -  {0} MT/s' -f $speed) }
            $specs.Add(@{ Label = 'MEMORY'; Value = $value })
        }
    }
    catch { }

    try {
        $disks = @(Get-PhysicalDisk -ErrorAction Stop)
        if ($disks.Count -eq 0) { throw 'no physical disks' }
        $value = Format-Capacity (($disks | Measure-Object -Property Size -Sum).Sum)
        $kinds = @($disks | ForEach-Object { [string]$_.BusType } | Where-Object { $_ -and $_ -ne 'Unknown' } | Select-Object -Unique)
        if ($kinds.Count -gt 0) { $value += ('  -  ' + ($kinds -join ' + ')) }
        $specs.Add(@{ Label = 'STORAGE'; Value = $value })
    }
    catch {
        try {
            $disks = @(Get-CimInstance Win32_DiskDrive -ErrorAction Stop)
            if ($disks.Count -gt 0) {
                $specs.Add(@{ Label = 'STORAGE'; Value = (Format-Capacity (($disks | Measure-Object -Property Size -Sum).Sum)) })
            }
        }
        catch { }
    }

    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        if ($os) {
            $value = ((([string]$os.Caption) -replace '^Microsoft\s+', '')).Trim()
            if ($os.BuildNumber) { $value += ('  -  build ' + [string]$os.BuildNumber) }
            $specs.Add(@{ Label = 'OS'; Value = $value })
        }
    }
    catch { }

    $script:HardwareSpecsCache = $specs.ToArray()
    return $script:HardwareSpecsCache
}

function Update-HardwareSpecs {
    if (-not $script:HardwareSpecs) { return }
    if ($script:CurrentCat -ne 'Hardware' -or $script:ActiveTab -eq 'settings') {
        $script:HardwareSpecs.Visibility = 'Collapsed'
        return
    }
    $script:HardwareSpecs.Visibility = 'Visible'
    if ($script:HardwareSpecsTheme -eq $script:ThemeName -and $script:HardwareSpecsPanel.Children.Count -gt 0) { return }

    $script:HardwareSpecsPanel.Children.Clear()
    foreach ($item in @(Get-HardwareSpecs)) {
        $block = New-Object System.Windows.Controls.StackPanel
        $block.Margin = [System.Windows.Thickness]::new(0, 0, 28, 0)
        $label = New-Object System.Windows.Controls.TextBlock
        $label.Text = [string]$item.Label
        $label.FontSize = 8.5
        $label.FontWeight = [System.Windows.FontWeights]::SemiBold
        $label.Foreground = Get-ThemeBrush 'TextDim'
        $label.Margin = [System.Windows.Thickness]::new(0, 0, 0, 4)
        $value = New-Object System.Windows.Controls.TextBlock
        $value.Text = [string]$item.Value
        $value.FontSize = 11.5
        $value.FontWeight = [System.Windows.FontWeights]::SemiBold
        $value.Foreground = Get-ThemeBrush 'Text'
        $value.TextTrimming = 'CharacterEllipsis'
        $value.MaxWidth = 320
        [void]$block.Children.Add($label)
        [void]$block.Children.Add($value)
        [void]$script:HardwareSpecsPanel.Children.Add($block)
    }
    $script:HardwareSpecsTheme = $script:ThemeName
}

function Show-TweakInfo([string]$id) {
    $tweak = $script:TweakById[$id]
    if (-not $tweak) { return }
    $message = $tweak.Name + '  (' + (Get-CategoryName $tweak.Cat) + ')'
    $message += "`n`n" + $tweak.Desc
    if ($tweak.Note) { $message += "`n`nNote: " + $tweak.Note }
    if ($tweak.Risk -ne 'Low') { $message += "`n`nRisk: " + $tweak.Risk }
    $message += "`n`nid: " + $tweak.Id
    [System.Windows.MessageBox]::Show($message, 'HYP Tweaks', 'OK', 'Information') | Out-Null
}

function New-TweakCard($tweak) {
    $labelPart = $null
    $switchPart = $null
    $state = Get-TweakStatus $tweak $script:State $script:StatusContext
    $live = ($state -eq 'applied')
    $pending = $script:Pending.Contains($tweak.Id)

    $card = New-Object System.Windows.Controls.Border
    Set-CardColor $card 'Background' 'Card'
    Set-CardColor $card 'BorderBrush' 'CardBorder'
    $card.BorderThickness = [System.Windows.Thickness]::new(1)
    $card.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $card.Padding = [System.Windows.Thickness]::new(15, 13, 15, 11)
    $card.Margin = [System.Windows.Thickness]::new(0, 0, 12, 12)
    $card.Tag = $tweak.Id

    $card.Add_MouseEnter({
        param($s, $e)
        if (-not $script:Pending.Contains([string]$s.Tag)) { $s.BorderBrush = Get-ThemeBrush 'CardHover' }
    })
    $card.Add_MouseLeave({
        param($s, $e)
        if (-not $script:Pending.Contains([string]$s.Tag)) { $s.BorderBrush = Get-ThemeBrush 'CardBorder' }
    })

    $shell = New-Object System.Windows.Controls.Grid
    $rowBody = New-Object System.Windows.Controls.RowDefinition
    $rowBody.Height = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    $rowFill = New-Object System.Windows.Controls.RowDefinition
    $rowFill.Height = [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star)
    $rowLine = New-Object System.Windows.Controls.RowDefinition
    $rowLine.Height = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    $rowFoot = New-Object System.Windows.Controls.RowDefinition
    $rowFoot.Height = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    [void]$shell.RowDefinitions.Add($rowBody)
    [void]$shell.RowDefinitions.Add($rowFill)
    [void]$shell.RowDefinitions.Add($rowLine)
    [void]$shell.RowDefinitions.Add($rowFoot)

    $body = New-Object System.Windows.Controls.StackPanel
    $body.Background = [System.Windows.Media.Brushes]::Transparent
    $body.Tag = $tweak.Id
    if ($tweak.Mode -ne 'run') {
        $body.Cursor = 'Hand'
        $body.Add_MouseLeftButtonUp({ param($s, $e) Toggle-CardByClick ([string]$s.Tag) })
    }

    $tagRow = New-Object System.Windows.Controls.WrapPanel
    [void]$tagRow.Children.Add((New-CategoryChip (Get-CategoryName $tweak.Cat)))
    if ($tweak.Risk -ne 'Low') { [void]$tagRow.Children.Add((New-RiskBadge $tweak.Risk)) }
    if ($tweak.Reboot) { [void]$tagRow.Children.Add((New-Badge 'REBOOT' 'TextSoft' 'Btn' 'Divider')) }
    if ($tweak.OneWay) { [void]$tagRow.Children.Add((New-Badge 'ONE-WAY' 'Warn' 'WarnBg' 'WarnBorder')) }
    if ($tweak.Mode -eq 'run') { [void]$tagRow.Children.Add((New-Badge 'ACTION' 'TextSoft' 'Btn' 'Divider')) }
    [void]$body.Children.Add($tagRow)

    $title = New-Object System.Windows.Controls.TextBlock
    $title.Text = $tweak.Name
    $title.FontSize = 13.5
    $title.FontWeight = [System.Windows.FontWeights]::SemiBold
    Set-CardColor $title 'Foreground' 'Text'
    $title.TextWrapping = 'Wrap'
    $title.Margin = [System.Windows.Thickness]::new(0, 9, 0, 0)
    [void]$body.Children.Add($title)

    $desc = New-Object System.Windows.Controls.TextBlock
    $desc.Text = $tweak.Desc
    $desc.FontSize = 11.5
    Set-CardColor $desc 'Foreground' 'TextSoft'
    $desc.TextWrapping = 'Wrap'
    $desc.Margin = [System.Windows.Thickness]::new(0, 6, 0, 0)
    [void]$body.Children.Add($desc)

    if ($tweak.Note) {
        $note = New-Object System.Windows.Controls.TextBlock
        $note.Text = $tweak.Note
        $note.FontSize = 10.5
        Set-CardColor $note 'Foreground' 'TextDim'
        $note.TextWrapping = 'Wrap'
        $note.Margin = [System.Windows.Thickness]::new(0, 5, 0, 0)
        [void]$body.Children.Add($note)
    }

    $tip = $tweak.Desc
    if ($tweak.Note) { $tip = $tip + "`r`n`r`n" + $tweak.Note }
    $tip = $tip + "`r`n`r`nid: " + $tweak.Id
    $card.ToolTip = $tip

    $line = New-Object System.Windows.Controls.Border
    $line.Height = 1
    Set-CardColor $line 'Background' 'Divider'
    $line.Margin = [System.Windows.Thickness]::new(-15, 12, -15, 0)

    $foot = New-Object System.Windows.Controls.Grid
    $foot.Margin = [System.Windows.Thickness]::new(0, 9, 0, 0)
    $colActions = New-Object System.Windows.Controls.ColumnDefinition
    $colSpace = New-Object System.Windows.Controls.ColumnDefinition
    $colSpace.Width = [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star)
    $colRight = New-Object System.Windows.Controls.ColumnDefinition
    [void]$foot.ColumnDefinitions.Add($colActions)
    [void]$foot.ColumnDefinitions.Add($colSpace)
    [void]$foot.ColumnDefinitions.Add($colRight)

    $actions = New-Object System.Windows.Controls.StackPanel
    $actions.Orientation = 'Horizontal'
    $actions.VerticalAlignment = 'Center'

    if ($tweak.Mode -ne 'run') {
        $plus = New-Object System.Windows.Controls.Button
        $plus.Style = $script:Window.FindResource('CardBtn')
        $plus.Content = [string][char]0xE710
        $plus.ToolTip = 'Queue this tweak on or off'
        $plus.Tag = $tweak.Id
        $plus.Add_Click({ param($s, $e) Toggle-CardByClick ([string]$s.Tag) })
        [void]$actions.Children.Add($plus)
    }

    $infoBtn = New-Object System.Windows.Controls.Button
    $infoBtn.Style = $script:Window.FindResource('CardBtn')
    $infoBtn.Content = [string][char]0xE946
    $infoBtn.ToolTip = 'What this tweak does'
    $infoBtn.Tag = $tweak.Id
    $infoBtn.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $infoBtn.Add_Click({ param($s, $e) Show-TweakInfo ([string]$s.Tag) })
    [void]$actions.Children.Add($infoBtn)

    [void]$foot.Children.Add($actions)

    $right = New-Object System.Windows.Controls.StackPanel
    $right.Orientation = 'Horizontal'
    $right.VerticalAlignment = 'Center'
    $right.HorizontalAlignment = 'Right'

    if ($tweak.Mode -eq 'run') {
        $runBtn = New-Object System.Windows.Controls.Button
        $runBtn.Style = $script:Window.FindResource('Btn')
        $runBtn.Content = 'Run'
        $runBtn.MinWidth = 66
        $runBtn.Tag = $tweak.Id
        $runBtn.Add_Click({ param($s, $e) Start-SingleAction ([string]$s.Tag) })
        [void]$right.Children.Add($runBtn)
    }
    else {
        $status = New-Object System.Windows.Controls.TextBlock
        $status.FontSize = 9.5
        $status.FontWeight = [System.Windows.FontWeights]::SemiBold
        $status.VerticalAlignment = 'Center'
        $status.Margin = [System.Windows.Thickness]::new(0, 0, 9, 0)

        $look = Get-StatusLook $tweak $state $pending
        $status.Text = $look.Text
        Set-CardColor $status 'Foreground' $look.Key
        [void]$right.Children.Add($status)
        $labelPart = $status

        $switch = New-Object System.Windows.Controls.Primitives.ToggleButton
        $switch.Style = $script:Window.FindResource('Switch')
        $switch.Tag = $tweak.Id
        $switch.IsChecked = if ($pending) { [bool]$script:Pending[$tweak.Id] } else { $live }
        $switch.ToolTip = 'Queue this tweak on or off'
        $switch.Add_Click({
            param($s, $e)
            $id = [string]$s.Tag
            if (-not (Set-Pending $id ([bool]$s.IsChecked))) {
                $s.IsChecked = -not [bool]$s.IsChecked
                Show-UpgradeDialog
            }
        })
        [void]$right.Children.Add($switch)
        $switchPart = $switch
    }

    [System.Windows.Controls.Grid]::SetColumn($right, 2)
    [void]$foot.Children.Add($right)

    [void]$shell.Children.Add($body)
    [System.Windows.Controls.Grid]::SetRow($line, 2)
    [void]$shell.Children.Add($line)
    [System.Windows.Controls.Grid]::SetRow($foot, 3)
    [void]$shell.Children.Add($foot)
    $card.Child = $shell

    if ($pending) { Set-CardColor $card 'BorderBrush' 'AccentBorder' }
    $script:CardParts[$card] = @{ Card = $card; Label = $labelPart; Switch = $switchPart }
    return $card
}

# The parts of the card that is on screen right now for this id. Resolving
# through CardCache means a card being rebuilt for a theme switch is never the
# one a click or a queue change touches.
function Get-CardParts([string]$id) {
    $card = $script:CardCache[$id]
    if ($null -eq $card) { return $null }
    return $script:CardParts[$card]
}

function Update-CardState([string]$id) {
    $pending = $script:Pending.Contains($id)
    $tweak = $script:TweakById[$id]
    $parts = Get-CardParts $id
    $card = if ($parts) { $parts.Card } else { $null }
    $label = if ($parts) { $parts.Label } else { $null }
    if ($card) {
        $borderKey = if ($pending) { 'AccentBorder' } else { 'CardBorder' }
        Set-CardColor $card 'BorderBrush' $borderKey
    }
    if ($label -and $tweak) {
        $state = if ($pending) { '' } else { Get-TweakStatus $tweak $script:State $script:StatusContext }
        $look = Get-StatusLook $tweak $state $pending
        $label.Text = $look.Text
        Set-CardColor $label 'Foreground' $look.Key
    }
}

# Applied count for the pill in the page header. Reading the live status of
# every tweak costs a few hundred milliseconds, so the total is cached and only
# recomputed when the system state actually changes - never on a tab switch.
function Get-ActiveCount {
    if ($script:ActiveCount -lt 0) {
        $count = 0
        foreach ($tweak in $script:Tweaks) {
            if ($tweak.Mode -eq 'run') { continue }
            if ((Get-TweakStatus $tweak $script:State $script:StatusContext) -eq 'applied') { $count++ }
        }
        $script:ActiveCount = $count
    }
    return $script:ActiveCount
}

function Update-ActivePill {
    $script:ActiveText.Text = ('{0} ACTIVE' -f (Get-ActiveCount))
}

function Toggle-ToolsPanel {
    $show = ($script:ToolsPanel.Visibility -ne 'Visible')
    $script:ToolsPanel.Visibility = if ($show) { 'Visible' } else { 'Collapsed' }
    $script:BtnFilters.Tag = if ($show) { 'on' } else { '' }
}

function Set-Pending([string]$id, [bool]$target, [switch]$Quiet) {
    if (-not $script:TweakById.ContainsKey($id)) { return $true }
    $tweak = $script:TweakById[$id]
    if ($tweak.Mode -eq 'run') { return $true }
    if ($target -and -not (Test-CanQueueApply $id)) {
        Write-AppLog ('Free apply limit reached, blocked: ' + $id) 'Warn'
        return $false
    }
    $live = ((Get-TweakStatus $tweak $script:State $script:StatusContext) -eq 'applied')
    if ($target -eq $live) {
        if ($script:Pending.Contains($id)) { $script:Pending.Remove($id) }
    }
    else {
        $script:Pending[$id] = $target
    }
    if (-not $Quiet) {
        Update-CardState $id
        Update-Footer
    }
    return $true
}

function Toggle-CardByClick([string]$id) {
    $parts = Get-CardParts $id
    $switch = if ($parts) { $parts.Switch } else { $null }
    if (-not $switch) { return }
    $switch.IsChecked = -not [bool]$switch.IsChecked
    if (-not (Set-Pending $id ([bool]$switch.IsChecked))) {
        $switch.IsChecked = -not [bool]$switch.IsChecked
        Show-UpgradeDialog
    }
}

function Update-Footer {
    if ($script:BatchActive) { return }
    $count = $script:Pending.Count
    if (-not $script:IsAdmin) {
        if ($count -gt 0) { $script:StatusText.Text = ("{0} pending change(s) - administrator rights required" -f $count) }
        elseif ($script:UiInitialized) { $script:StatusText.Text = 'Read-only mode - relaunch as administrator to change anything' }
        $script:BtnApply.IsEnabled = $false
        $script:BtnPreview.IsEnabled = ($count -gt 0)
        return
    }
    if ($count -eq 0) {
        $script:StatusText.Text = 'No pending changes'
        $script:BtnApply.Content = 'Apply changes'
        $script:BtnApply.IsEnabled = $false
        $script:BtnPreview.IsEnabled = $false
    }
    else {
        $script:StatusText.Text = ("{0} pending change(s) - not applied yet" -f $count)
        $script:BtnApply.Content = ("Apply changes ({0})" -f $count)
        $script:BtnApply.IsEnabled = $true
        $script:BtnPreview.IsEnabled = $true
    }
}

# ------------------------------------------------------------- card build ----

function Get-FilteredTweaks {
    $term = $script:Search.Trim().ToLowerInvariant()
    $list = @()
    foreach ($tweak in $script:Tweaks) {
        if ($script:CurrentCat -ne 'All' -and $tweak.Cat -ne $script:CurrentCat) { continue }
        if ($script:CurrentCat -eq 'Hardware' -and $script:CurrentGroup -ne 'All' -and [string]$tweak.Group -ne $script:CurrentGroup) { continue }
        if ($script:HideRisky -and $tweak.Risk -eq 'High') { continue }
        if ($term) {
            $haystack = ('{0} {1} {2} {3}' -f $tweak.Name, $tweak.Desc, $tweak.Cat, $tweak.Id).ToLowerInvariant()
            if (-not $haystack.Contains($term)) { continue }
        }
        $list += $tweak
    }
    return $list
}

function Update-HeaderText {
    $cat = $script:Categories | Where-Object { $_.Key -eq $script:CurrentCat } | Select-Object -First 1
    if ($cat) {
        $script:CategoryTitle.Text = $cat.Name
        $script:CategorySub.Text = ('{0}   -   {1} tweaks' -f $cat.Sub, $script:BuildQueue.Count)
    }
    Update-HardwareTabs
    Update-HardwareSpecs
}

# ---------------------------------------------------------- loading screen ---

# The loading screen covers the whole body, so the catalogue is invisible and
# unclickable until the cards are built. To keep the wait from feeling empty the
# screen shows a PC fact or a Windows tip, swapping to the next one every few
# seconds.
$script:LoadingNotes = @(
    @{ Kind = 'DID YOU KNOW'; Text = 'Windows keeps recently read files in RAM, which is why an app usually opens faster the second time you launch it.' },
    @{ Kind = 'TIP'; Text = 'Ctrl + Shift + Esc opens Task Manager straight away, with no menu in between.' },
    @{ Kind = 'DID YOU KNOW'; Text = 'A 144 Hz screen draws a new frame every 6.9 ms. A 60 Hz screen takes 16.7 ms to show the next one.' },
    @{ Kind = 'TIP'; Text = 'Win + V opens clipboard history. Switch it on once and every copy you make is kept there.' },
    @{ Kind = 'DID YOU KNOW'; Text = 'SSDs have no moving parts, so a random read costs about the same as a sequential one.' },
    @{ Kind = 'TIP'; Text = 'Shift + right-click a file and pick Copy as path to paste its full location anywhere.' },
    @{ Kind = 'DID YOU KNOW'; Text = "IBM's first hard drive, the 305 RAMAC, held 5 MB and weighed about a tonne." },
    @{ Kind = 'TIP'; Text = 'Win plus an arrow key snaps a window. Add Shift to throw it to the next monitor.' },
    @{ Kind = 'DID YOU KNOW'; Text = 'A modern CPU transistor is a few nanometres wide: thousands of times thinner than a human hair.' },
    @{ Kind = 'TIP'; Text = 'Win + X opens the quick link menu: Terminal, Device Manager and Disk Management in one list.' },
    @{ Kind = 'DID YOU KNOW'; Text = 'The standby memory Task Manager reports is cached data Windows hands back the moment an app asks for it.' },
    @{ Kind = 'DID YOU KNOW'; Text = 'Windows 95 shipped on 13 floppy disks. The whole operating system was smaller than one photo today.' },
    @{ Kind = 'TIP'; Text = 'Win + Comma peeks at the desktop without minimising a single window.' },
    @{ Kind = 'TIP'; Text = 'Hover the taskbar clock: the tooltip shows the date, the week number and the day it is.' }
)
$script:LoadingNoteIndex = 0
$script:LoadingNoteTimer = $null

function Show-LoadingNote([int]$index) {
    if ($null -eq $script:FactText -or $script:LoadingNotes.Count -eq 0) { return }
    $note = $script:LoadingNotes[$index % $script:LoadingNotes.Count]
    $script:FactKind.Text = [string]$note.Kind
    $script:FactText.Text = [string]$note.Text
    try {
        $fade = New-Object System.Windows.Media.Animation.DoubleAnimation(0.0, 1.0, [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(260)))
        $script:FactText.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
    }
    catch { }
}

function Start-LoadingNotes {
    if ($null -eq $script:FactText -or $script:LoadingNotes.Count -eq 0) { return }
    # Show-Loading is called on every warm-up step: only the first call picks a
    # note, so the fact on screen is not replaced every few milliseconds.
    if ($null -ne $script:LoadingNoteTimer -and $script:LoadingNoteTimer.IsEnabled) { return }
    $script:LoadingNoteIndex = Get-Random -Minimum 0 -Maximum $script:LoadingNotes.Count
    Show-LoadingNote $script:LoadingNoteIndex
    if ($script:BuildSynchronous) { return }
    if ($null -eq $script:LoadingNoteTimer) {
        $script:LoadingNoteTimer = New-Object System.Windows.Threading.DispatcherTimer
        $script:LoadingNoteTimer.Interval = [TimeSpan]::FromMilliseconds(2600)
        $script:LoadingNoteTimer.Add_Tick({
            $script:LoadingNoteIndex = ($script:LoadingNoteIndex + 1) % $script:LoadingNotes.Count
            Show-LoadingNote $script:LoadingNoteIndex
        })
    }
    $script:LoadingNoteTimer.Start()
}

function Stop-LoadingNotes {
    if ($null -ne $script:LoadingNoteTimer) { $script:LoadingNoteTimer.Stop() }
}

function Show-Loading([string]$status, [double]$percent) {
    if ($null -eq $script:LoadingOverlay) { return }
    $script:LoadingOverlay.Visibility = 'Visible'
    if ($status) { $script:LoadingStatus.Text = $status }
    if ($percent -lt 0) { $percent = 0 }
    if ($percent -gt 100) { $percent = 100 }
    $script:LoadingBar.Width = [Math]::Round(320 * ($percent / 100), 1)
    Start-LoadingNotes
}

function Hide-Loading {
    Stop-LoadingNotes
    if ($null -ne $script:LoadingOverlay) { $script:LoadingOverlay.Visibility = 'Collapsed' }
}

# ------------------------------------------------------------- card cache ----

# Building a card is the slow half of a tab switch. Every card is built once
# behind the loading screen and then kept, so a tab switch only re-parents
# ready-made elements and never waits on card construction again.
$script:CardCache      = @{}
$script:CardCacheTheme = ''
$script:CardMountOrder = @()
$script:EmptyNote      = $null
$script:WarmQueue      = @()
$script:WarmIndex      = 0
$script:WarmBatch      = 5
$script:WarmTimer      = $null
# Non-null only while a replacement set is being built (theme switch). The live
# CardCache and the cards on screen are untouched until the swap at the end.
$script:NextCache      = $null

function Reset-CardCache {
    $script:CardCache = @{}
    $script:CardCacheTheme = ''
    $script:CardMountOrder = @()
    # The recorded paint colours belong to the cards that are being thrown away.
    if ($null -ne $script:ThemeRefs) { $script:ThemeRefs.Clear() }
    $script:EmptyNote = $null
    if ($null -ne $script:CardsPanel) { $script:CardsPanel.Children.Clear() }
    $script:CardParts = @{}
}

# Every card is mounted in the panel once (behind the loading screen). A tab
# switch then only flips Visibility, so nothing is detached, rebuilt or
# measured again for the cards a tab does not show.
function Mount-Cards {
    $script:CardsPanel.Children.Clear()
    $script:CardMountOrder = @()
    $note = New-Object System.Windows.Controls.TextBlock
    $note.Text = 'No tweaks match this filter.'
    $note.FontSize = 12
    Set-CardColor $note 'Foreground' 'TextDim'
    $note.Margin = [System.Windows.Thickness]::new(4, 20, 0, 0)
    $note.Visibility = 'Collapsed'
    [void]$script:CardsPanel.Children.Add($note)
    $script:EmptyNote = $note
    foreach ($tweak in $script:Tweaks) {
        [void]$script:CardsPanel.Children.Add((Get-CardView $tweak))
        $script:CardMountOrder += [string]$tweak.Id
    }
}

function Get-CardView($tweak) {
    $id = [string]$tweak.Id
    $cache = $script:CardCache
    if ($null -ne $script:NextCache) { $cache = $script:NextCache }
    $card = $cache[$id]
    if ($null -ne $card) { return $card }
    $card = New-TweakCard $tweak
    $cache[$id] = $card
    return $card
}

function Finish-CardWarmup {
    if ($null -ne $script:WarmTimer) { $script:WarmTimer.Stop() }
    for ($i = $script:WarmIndex; $i -lt $script:WarmQueue.Count; $i++) {
        [void](Get-CardView $script:WarmQueue[$i])
    }
    $script:WarmIndex = $script:WarmQueue.Count
    if ($null -ne $script:NextCache) {
        # The replacements are ready: swap them in where the user is, keeping the
        # scroll position. No loading screen is involved.
        $offset = 0
        if ($null -ne $script:CardsScroll) { $offset = [double]$script:CardsScroll.VerticalOffset }
        $replaced = $script:CardCache
        $script:CardCache = $script:NextCache
        $script:NextCache = $null
        foreach ($oldCard in $replaced.Values) { if ($null -ne $oldCard) { $script:CardParts.Remove($oldCard) } }
        if ($script:UiInitialized) {
            Mount-Cards
            Refresh-Cards
            # Anything queued after its new card was built still has to show up.
            foreach ($id in @($script:Pending.Keys)) { Update-CardState ([string]$id) }
            if ($offset -gt 0 -and $null -ne $script:CardsScroll) {
                $script:CardsScroll.ScrollToVerticalOffset($offset)
            }
        }
        return
    }
    # Refresh first: the header builds the hardware spec strip, and that should
    # happen behind the loading screen rather than after it lifts.
    if ($script:UiInitialized) {
        Show-Loading 'Finishing up...' 100
        Refresh-Cards
        Warm-TabLayouts
    }
    Hide-Loading
}

function Step-CardWarmup {
    $built = 0
    while ($script:WarmIndex -lt $script:WarmQueue.Count -and $built -lt $script:WarmBatch) {
        $tweak = $script:WarmQueue[$script:WarmIndex]
        $card = Get-CardView $tweak
        # The rebuild only fills the replacement cache. Swapping cards into the panel
        # one at a time forced a full panel layout per batch and cost more than
        # building them; Finish-CardWarmup swaps the whole set in a single pass.
        $script:WarmIndex++
        $built++
    }
    if ($script:WarmIndex -ge $script:WarmQueue.Count) { Finish-CardWarmup; return }
    if ($null -eq $script:NextCache) {
        Show-Loading ('Building {0} / {1} tweaks' -f $script:WarmIndex, $script:WarmQueue.Count) (100 * $script:WarmIndex / $script:WarmQueue.Count)
    }
}

function Start-CardWarmup([switch]$Silent) {
    # The startup warm owns the loading screen; never take it over silently.
    if ($Silent -and $null -ne $script:LoadingOverlay -and $script:LoadingOverlay.Visibility -eq 'Visible') { $Silent = $false }
    $script:ActiveCount = -1
    $script:CardCacheTheme = [string]$script:ThemeName
    if ($Silent) {
        # Rebuild beside the live cards; any earlier unfinished rebuild is simply
        # dropped, because nothing ever pointed the live cards at it.
        $script:NextCache = @{}
    }
    else {
        $script:NextCache = $null
        Reset-CardCache
    }
    $script:WarmQueue = @($script:Tweaks)
    $script:WarmIndex = 0
    if (-not $Silent) { Show-Loading ('Building 0 / {0} tweaks' -f $script:WarmQueue.Count) 0 }
    if ($null -eq $script:WarmTimer) {
        $script:WarmTimer = New-Object System.Windows.Threading.DispatcherTimer
        $script:WarmTimer.Interval = [TimeSpan]::FromMilliseconds(1)
        $script:WarmTimer.Add_Tick({ Step-CardWarmup })
    }
    if ($script:BuildSynchronous -or $script:WarmQueue.Count -eq 0) {
        Finish-CardWarmup
        return
    }
    $script:WarmTimer.Start()
}

# ----------------------------------------------------------------- scroll -----

# WPF's wheel scroll jumps a fixed number of lines, which reads as jumpy with
# hundreds of cards. We ease towards the wheel target instead, driven by
# CompositionTarget.Rendering so the motion is locked to the display's refresh
# rate (vsync) instead of a free-running timer: that is what makes it 60 fps
# smooth instead of 'kind of smooth'.
$script:ScrollStates     = @{}   # scroller -> target offset
$script:ScrollRenderHook  = $null # CompositionTarget.Rendering handler (added once)
$script:ScrollStopwatch   = $null # measures the real frame delta

function Step-SmoothScroll {
    $anyBusy = $false
    try {
        $dt = if ($script:ScrollStopwatch) { [Math]::Min(0.05, $script:ScrollStopwatch.Elapsed.TotalSeconds) } else { 1.0 / 60.0 }
        if ($dt -le 0) { $dt = 1.0 / 60.0 }
        $script:ScrollStopwatch.Restart()
        # Frame-rate independent exponential ease: ~12/s time constant gives a
        # ~300 ms glide that lasts the same on 60/120/144 Hz displays.
        $factor = 1.0 - [Math]::Exp(-12.0 * $dt)
        foreach ($scroller in @($script:ScrollStates.Keys)) {
            try {
                $target = [double]$script:ScrollStates[$scroller]
                $current = [double]$scroller.VerticalOffset
                $delta = $target - $current
                if ([Math]::Abs($delta) -lt 0.5) {
                    $scroller.ScrollToVerticalOffset($target)
                    $script:ScrollStates.Remove($scroller)
                    continue
                }
                $anyBusy = $true
                $scroller.ScrollToVerticalOffset($current + ($delta * $factor))
            }
            catch { $script:ScrollStates.Remove($scroller) }
        }
    }
    catch { $anyBusy = $false }
    if (-not $anyBusy -and $script:ScrollRenderHook) {
        try { [System.Windows.Media.CompositionTarget]::remove_Rendering($script:ScrollRenderHook) } catch { }
        $script:ScrollRenderHook = $null
        $script:ScrollStopwatch = $null
    }
}

function Connect-SmoothScroll([System.Windows.Controls.ScrollViewer]$scroller) {
    $scroller.Add_PreviewMouseWheel({
        param($s, $e)
        $scrollable = [double]$s.ScrollableHeight
        if ($scrollable -le 0) { return }
        $e.Handled = $true
        $step = 100
        $from = [double]$s.VerticalOffset
        if ($script:ScrollStates.ContainsKey($s)) { $from = [double]$script:ScrollStates[$s] }
        $to = $from + $(if ($e.Delta -gt 0) { -$step } else { $step })
        $to = [Math]::Max(0, [Math]::Min($scrollable, $to))
        $script:ScrollStates[$s] = $to
        if (-not $script:ScrollRenderHook) {
            $script:ScrollStopwatch = [System.Diagnostics.Stopwatch]::StartNew()
            $script:ScrollRenderHook = [System.EventHandler]{ Step-SmoothScroll }
            [System.Windows.Media.CompositionTarget]::add_Rendering($script:ScrollRenderHook)
        }
    })
}

function Update-CardsWidth {
    if (-not $script:CardsPanel) { return }
    $w = $script:CardsScroll.ViewportWidth
    if ($w -le 0) { $w = $script:CardsScroll.ActualWidth - 36 }
    if ($w -gt 0) { $script:CardsPanel.Width = [Math]::Max(240, $w) }
}

function Refresh-Cards {
    # While the loading screen warms the cache the panel is covered anyway;
    # Finish-CardWarmup refreshes once every card exists. A rebuild in the
    # background leaves the live cards alone, so it must not block a tab switch.
    if ($null -eq $script:NextCache -and $null -ne $script:WarmTimer -and $script:WarmTimer.IsEnabled) { return }

    $script:ScrollStates.Remove($script:CardsScroll)
    $script:CardsScroll.ScrollToTop()
    $script:BuildQueue = @(Get-FilteredTweaks)
    Update-HeaderText
    Update-ActivePill

    if ($null -eq $script:EmptyNote -or $script:CardMountOrder.Count -ne $script:Tweaks.Count) { Mount-Cards }

    $wanted = @{}
    foreach ($tweak in $script:BuildQueue) { $wanted[[string]$tweak.Id] = $true }
    foreach ($id in $script:CardMountOrder) {
        $vis = if ($wanted.ContainsKey($id)) { 'Visible' } else { 'Collapsed' }
        $card = $script:CardCache[$id]
        if ($null -ne $card -and [string]$card.Visibility -ne $vis) { $card.Visibility = $vis }
        # Half-swapped cards during a theme rebuild: whichever copy is on screen
        # also has to follow the current filter.
        if ($null -ne $script:NextCache) {
            $newCard = $script:NextCache[$id]
            if ($null -ne $newCard -and [string]$newCard.Visibility -ne $vis) { $newCard.Visibility = $vis }
        }
    }
    $script:EmptyNote.Visibility = if ($script:BuildQueue.Count -eq 0) { 'Visible' } else { 'Collapsed' }
}

# Each tab gets its layout built once behind the loading screen, so the first
# click on a tab costs the same as every later one. Hardware also gets its
# sub-tab rows, and the spec strip is read while the overlay is still up.
function Warm-TabLayouts {
    if (-not $script:UiInitialized -or $null -eq $script:CardsPanel) { return }
    $savedCat = $script:CurrentCat
    $savedGroup = $script:CurrentGroup
    foreach ($cat in @($script:Categories)) {
        $script:CurrentCat = [string]$cat.Key
        $groups = @('All')
        if ($script:CurrentCat -eq 'Hardware') { $groups = @('All') + @(Get-CategoryGroups 'Hardware') }
        foreach ($group in $groups) {
            $script:CurrentGroup = [string]$group
            Show-Loading ('Preparing {0}...' -f [string]$cat.Name) 100
            Refresh-Cards
            try { $script:CardsPanel.UpdateLayout() } catch { }
        }
    }
    $script:CurrentCat = $savedCat
    $script:CurrentGroup = $savedGroup
    Refresh-Cards
    try {
        $script:CardsPanel.UpdateLayout()
        $script:Window.UpdateLayout()
    }
    catch { }
}

# Cards currently on screen for the active filter.
function Get-VisibleCards {
    $list = @()
    foreach ($id in $script:CardMountOrder) {
        $card = $script:CardCache[$id]
        if ($null -ne $card -and $card.Visibility -eq 'Visible') { $list += $card }
    }
    return $list
}

# ------------------------------------------------------------------- nav -----

$script:NavExpanded = $false
$script:NavLabels = New-Object System.Collections.ArrayList
$script:NavTips = @{}
$script:NavLabelSize = 12.5
$script:NavExpandedWidth = 186

function Measure-NavText([string]$text) {
    $probe = New-Object System.Windows.Controls.TextBlock
    $probe.Text = $text
    $probe.FontFamily = $script:AppFont
    $probe.FontSize = $script:NavLabelSize
    $probe.Measure((New-Object System.Windows.Size([double]::PositiveInfinity, [double]::PositiveInfinity)))
    return [double]$probe.DesiredSize.Width
}

# Widest tab name decides how wide the opened rail has to be.
function Get-NavExpandedWidth {
    $widest = 0
    foreach ($label in $script:NavLabels) {
        if ($null -eq $label) { continue }
        $w = Measure-NavText ([string]$label.Text)
        if ($w -gt $widest) { $widest = $w }
    }
    if ($null -ne $script:NavSettingsLabel) {
        $w = Measure-NavText ([string]$script:NavSettingsLabel.Text)
        if ($w -gt $widest) { $widest = $w }
    }
    # icon slot (56) + name + right margin (12) + scrollbar allowance (18) + rounded up
    $wanted = 56 + [int][Math]::Ceiling($widest) + 12 + 18
    if ($wanted -lt 150) { $wanted = 150 }
    if ($wanted -gt 280) { $wanted = 280 }
    return $wanted
}

function New-NavRow([string]$glyph, [string]$label) {
    $row = New-Object System.Windows.Controls.StackPanel
    $row.Orientation = 'Horizontal'
    $icon = New-Object System.Windows.Controls.TextBlock
    $icon.Text = $glyph
    $icon.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $icon.FontSize = 17
    $icon.Width = 56
    $icon.TextAlignment = 'Center'
    $icon.VerticalAlignment = 'Center'
    [void]$row.Children.Add($icon)
    $text = New-Object System.Windows.Controls.TextBlock
    $text.Text = $label
    $text.FontFamily = $script:AppFont
    $text.FontSize = $script:NavLabelSize
    $text.VerticalAlignment = 'Center'
    $text.Margin = New-Object System.Windows.Thickness(0, 0, 12, 0)
    $text.TextTrimming = 'CharacterEllipsis'
    $text.Visibility = 'Collapsed'
    [void]$row.Children.Add($text)
    return @{ Row = $row; Label = $text }
}

function Update-NavExpansion {
    $expanded = [bool]$script:NavExpanded
    if ($null -eq $script:NavRail) { return }
    $vis = 'Collapsed'
    if ($expanded) { $vis = 'Visible' }
    foreach ($label in $script:NavLabels) {
        if ($null -ne $label) { $label.Visibility = $vis }
    }
    if ($null -ne $script:NavSettingsLabel) { $script:NavSettingsLabel.Visibility = $vis }
    foreach ($item in $script:NavList.Items) {
        if ($expanded) {
            $item.ToolTip = $null
        }
        elseif ($script:NavTips.ContainsKey($item)) {
            $item.ToolTip = [string]$script:NavTips[$item]
        }
    }
    # Slide the rail wider as an overlay; the layout column never changes.
    $from = 56
    $to = [int]$script:NavExpandedWidth
    if (-not $expanded) { $from = [int]$script:NavExpandedWidth; $to = 56 }
    $script:NavAnimTo = $to
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation
    $anim.From = [double]$from
    $anim.To = [double]$to
    $anim.Duration = [System.Windows.Duration][TimeSpan]::FromMilliseconds(170)
    $ease = New-Object System.Windows.Media.Animation.QuadraticEase
    $ease.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseOut
    $anim.EasingFunction = $ease
    $script:NavRail.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $anim)
}

function Set-NavExpanded([bool]$expanded) {
    if ([bool]$script:NavExpanded -eq $expanded) { return }
    $script:NavExpanded = $expanded
    Update-NavExpansion
}

function Rebuild-Nav {
    $script:SuppressNavEvent = $true
    $script:NavList.Items.Clear()
    $script:NavLabels.Clear()
    $script:NavTips = @{}
    $counts = @{}
    foreach ($tweak in $script:Tweaks) { $counts[$tweak.Cat] = 1 + [int]$counts[$tweak.Cat] }
    foreach ($cat in $script:Categories) {
        $count = if ($cat.Key -eq 'All') { $script:Tweaks.Count } else { [int]$counts[$cat.Key] }

        $item = New-Object System.Windows.Controls.ListBoxItem
        $navRow = New-NavRow ([string][char]([int]$cat.Icon)) ([string]$cat.Name)
        $item.Content = $navRow.Row
        $item.Tag = $cat.Key
        $tip = '{0}  ({1})' -f $cat.Name, $count
        $item.ToolTip = $tip
        $script:NavTips[$item] = $tip
        [void]$script:NavLabels.Add($navRow.Label)
        [System.Windows.Automation.AutomationProperties]::SetName($item, ('Category: ' + $cat.Name))
        [void]$script:NavList.Items.Add($item)
    }
    $script:NavExpandedWidth = Get-NavExpandedWidth
    Update-NavExpansion
    if ($script:ActiveTab -ne 'settings') {
        foreach ($item in $script:NavList.Items) {
            if ([string]$item.Tag -eq $script:CurrentCat) { $script:NavList.SelectedItem = $item; break }
        }
    }
    $script:SuppressNavEvent = $false
}

# --------------------------------------------------------------- workers -----

$script:WorkerScript = @'
$ErrorActionPreference = 'Continue'
. $LibPath
$script:LogSink = { param($line, $level) $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = $line }) }
Initialize-AppEnvironment
Initialize-AppTypes
. $CatalogPath

$byId = @{}
foreach ($tw in $Tweaks) { $byId[$tw.Id] = $tw }
$state = Get-AppState

if ($RestoreFirst) {
    $made = $false
    try { $made = [bool](New-HypRestorePoint) } catch {
        $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = "restore point failed: $($_.Exception.Message)" })
    }
    if (-not $made) {
        $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = 'no restore point was created - continuing without one' })
    }
}

if ($RunScript) {
    try {
        & ([scriptblock]::Create($RunScript)) 2>&1 | ForEach-Object {
            $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = [string]$_ })
        }
    }
    catch {
        $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = "error: $($_.Exception.Message)" })
    }
}

$items = @($Items)
if ($items.Count -gt 0) {
    $total = $items.Count
    $index = 0
    foreach ($item in $items) {
        $index++
        $tweak = $byId[$item.Id]
        if (-not $tweak) { continue }
        $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = "[$index/$total] $($tweak.Name)" })
        try {
            if ($item.Apply) {
                if ($tweak.Mode -eq 'run') { [void](Invoke-TweakRun $tweak) }
                else { [void](Invoke-TweakApply $tweak $state) }
            }
            else { [void](Invoke-TweakRevert $tweak $state) }
        }
        catch {
            $Queue.Enqueue([pscustomobject]@{ Kind = 'log'; Text = "FAILED $($tweak.Name): $($_.Exception.Message)" })
        }
        $Queue.Enqueue([pscustomobject]@{ Kind = 'tick' })
    }
}

$Queue.Enqueue([pscustomobject]@{ Kind = 'done' })
'@

function Start-Worker {
    param($Items, [switch]$RestoreFirst, [string]$RunScript, [int]$Total = 0, [string]$Kind = 'apply')

    if ($script:BatchActive) { return }

    $script:Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $script:BatchActive = $true
    $script:BatchDone = 0
    $script:BatchTotal = $Total
    $script:BatchKind = $Kind
    $script:Progress.Visibility = 'Visible'
    $script:Progress.Maximum = [double]([Math]::Max(1, $Total))
    $script:Progress.Value = 0
    $script:BtnApply.IsEnabled = $false
    $script:StatusText.Text = 'Working - this can take a minute...'

    if ($script:LogPanel.Visibility -ne 'Visible') {
        $script:LogPanel.Visibility = 'Visible'
        $script:BtnLog.Content = 'Hide log'
    }

    $runspace = [runspacefactory]::CreateRunspace()
    $runspace.Open()
    $runspace.SessionStateProxy.SetVariable('Queue', $script:Queue)
    $runspace.SessionStateProxy.SetVariable('LibPath', (Join-Path $PSScriptRoot 'Lib.ps1'))
    $runspace.SessionStateProxy.SetVariable('CatalogPath', (Join-Path $PSScriptRoot 'Catalog.ps1'))
    $runspace.SessionStateProxy.SetVariable('Items', @($Items))
    $runspace.SessionStateProxy.SetVariable('RestoreFirst', [bool]$RestoreFirst)
    $runspace.SessionStateProxy.SetVariable('RunScript', $RunScript)

    $ps = [powershell]::Create()
    $ps.Runspace = $runspace
    [void]$ps.AddScript($script:WorkerScript)
    $script:BatchPS = $ps
    $script:BatchHandle = $ps.BeginInvoke()

    if (-not $script:Timer.IsEnabled) { $script:Timer.Start() }
}

function Drain-Queue {
    if (-not $script:BatchActive -or -not $script:Queue) { return }
    $item = $null
    while ($script:Queue.TryDequeue([ref]$item)) {
        if ($null -eq $item) { continue }
        switch ($item.Kind) {
            'log' { Add-LogLine ([string]$item.Text) }
            'tick' {
                $script:BatchDone++
                $script:Progress.Value = $script:BatchDone
                if ($script:BatchTotal -gt 0) {
                    $script:StatusText.Text = ("Working... {0} of {1}" -f $script:BatchDone, $script:BatchTotal)
                }
            }
            'done' { Complete-Batch; return }
        }
    }
}

function Complete-Batch {
    $script:BatchActive = $false
    $script:Timer.Stop()
    if ($script:BatchPS) {
        try { [void]$script:BatchPS.EndInvoke($script:BatchHandle) } catch { }
        try { $script:BatchPS.Dispose() } catch { }
        $script:BatchPS = $null
        $script:BatchHandle = $null
    }
    $script:Progress.Visibility = 'Collapsed'
    $script:State = Get-AppState
    $script:StatusContext = Get-StatusContext
    $script:ActiveCount = -1
    Update-EditionPanel
    foreach ($id in @($script:Pending.Keys)) { $script:Pending.Remove($id) }
    Refresh-Cards
    $script:BtnApply.IsEnabled = $false
    $script:BtnApply.Content = 'Apply changes'
    $script:StatusText.Text = if ($script:BatchKind -eq 'restore') {
        'Restore point task finished - see the log for the result'
    }
    else {
        'Finished - review the log. Settings are now live; reboot where flagged.'
    }
}

$script:Timer = New-Object System.Windows.Threading.DispatcherTimer
$script:Timer.Interval = [TimeSpan]::FromMilliseconds(120)
$script:Timer.Add_Tick({ Drain-Queue })

# ------------------------------------------------------------ apply/undo -----

function Show-AdminNeeded {
    $result = [System.Windows.MessageBox]::Show(
        'HYP Tweaks needs administrator rights to change system settings. Relaunch elevated now?',
        'HYP Tweaks', 'YesNo', 'Warning')
    if ($result -eq 'Yes') { Relaunch-AsAdmin }
}

function Relaunch-AsAdmin {
    $path = $PSCommandPath
    if (-not $path) { $path = (Join-Path $PSScriptRoot 'HYPTweaks.ps1') }
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', ('"' + $path + '"'))
    Start-Process powershell -Verb RunAs -ArgumentList $arguments
    $script:Window.Close()
}

function Get-OpDryRunLine($Op, [bool]$Revert, $Backups) {
    switch ([string]$Op.Kind) {
        'reg' {
            if ($Revert) {
                $remove = $false
                $target = $null
                if ($null -ne $Op['RevValue']) {
                    $target = $Op.RevValue
                }
                else {
                    $b = Find-Backup $Backups 'reg' @{ Hive = $Op.Hive; Path = $Op.Path; Name = $Op.Name }
                    if ($b -and $b.Existed) { $target = $b.Value } else { $remove = $true }
                }
                if ($remove) { return ("  reg {0}\{1} :: {2}: remove (restore original absence)" -f $Op.Hive, $Op.Path, $Op.Name) }
                return ("  reg {0}\{1} :: {2}: -> {3}" -f $Op.Hive, $Op.Path, $Op.Name, $target)
            }
            $cur = Read-RegEntry -Hive $Op.Hive -Path $Op.Path -Name $Op.Name
            $curText = if ($cur.Exists) { "{0} ({1})" -f $cur.Value, $cur.Type } else { '<missing>' }
            return ("  reg {0}\{1} :: {2}: {3} -> {4}" -f $Op.Hive, $Op.Path, $Op.Name, $curText, $Op.Value)
        }
        'service' {
            $svc = Get-CimInstance -ClassName Win32_Service -Filter ("Name='{0}'" -f $Op.Name) -ErrorAction SilentlyContinue
            $cur = if ($svc) { [string]$svc.StartMode } else { '<not found>' }
            if ($Revert) {
                $target = if ($Op['RevertStart']) { $Op.RevertStart } else {
                    $b = Find-Backup $Backups 'service' @{ Name = $Op.Name }
                    if ($b) { [string]$b.Start } else { 'Manual' }
                }
                return ("  service {0}: {1} -> {2}" -f $Op.Name, $cur, $target)
            }
            $target = if ($Op['Start']) { $Op.Start } else { 'Disabled' }
            return ("  service {0}: {1} -> {2}" -f $Op.Name, $cur, $target)
        }
        'task' {
            $task = Get-ScheduledTask -TaskPath $Op.TaskPath -TaskName $Op.TaskName -ErrorAction SilentlyContinue
            $cur = if ($task) { [string]$task.State } else { '<not found>' }
            if ($Revert) {
                $b = Find-Backup $Backups 'task' @{ TaskPath = $Op.TaskPath; TaskName = $Op.TaskName }
                $target = if ($b) { [string]$b.State } else { 'Ready' }
                return ("  task {0}{1}: {2} -> {3}" -f $Op.TaskPath, $Op.TaskName, $cur, $target)
            }
            $target = if ($Op['State']) { $Op.State } else { 'Disabled' }
            return ("  task {0}{1}: {2} -> {3}" -f $Op.TaskPath, $Op.TaskName, $cur, $target)
        }
        'cmd' {
            if ($Revert) {
                $c = if ($Op['RevertCmd']) { $Op.RevertCmd } else { '(no undo)' }
                return ("  cmd: {0}" -f $c)
            }
            return ("  cmd: {0}" -f $Op.Cmd)
        }
        'ps' {
            if ($Revert) {
                $c = if ($Op['RevertScript']) { '(revert script)' } else { '(no undo)' }
                return ("  script: {0}" -f $c)
            }
            return '  script: (PowerShell)'
        }
        'appx' { return ("  appx remove: {0}" -f $Op.Pattern) }
        'nic' {
            $props = (@($Op.Props.Keys) -join ', ')
            return ("  nic: {0} on all adapters" -f $props)
        }
        'iface' {
            $names = (@($Op.Values.Keys) -join ', ')
            return ("  tcpip interfaces: {0}" -f $names)
        }
        'bcd' {
            if ($Revert) {
                $c = if ($Op['RevertCmd']) { $Op.RevertCmd } else { "bcdedit /deletevalue $($Op.Key)" }
                return ("  bcd: {0}" -f $c)
            }
            return ("  bcd: {0} = {1}" -f $Op.Key, $Op.Value)
        }
        'timer' { return ("  timer resolution: {0} (100ns units)" -f $Op.HundredNanoseconds) }
        'plan' { return ("  power plan: {0}" -f $Op.Guid) }
        default { return ("  {0}" -f $Op.Kind) }
    }
}

function Show-DryRun {
    if ($script:Pending.Count -eq 0) {
        [System.Windows.MessageBox]::Show('No pending changes to preview.', 'HYP Tweaks') | Out-Null
        return
    }
    $lines = @()
    foreach ($id in @($script:Pending.Keys)) {
        $tweak = $script:TweakById[$id]
        if (-not $tweak) { continue }
        $revert = -not [bool]$script:Pending[$id]
        $action = if ($revert) { 'REVERT' } else { 'APPLY' }
        $lines += ("[{0}] {1}" -f $action, $tweak.Name)
        $backups = @()
        if ($revert -and $script:State.ContainsKey($id)) { $backups = @($script:State[$id].Backups) }
        foreach ($op in @($tweak.Ops)) {
            $lines += (Get-OpDryRunLine $op $revert $backups)
        }
        $lines += ''
    }
    $text = ($lines -join "`r`n")
    if ($text.Length -gt 60000) { $text = $text.Substring(0, 60000) + "`r`n... (truncated)" }
    [System.Windows.MessageBox]::Show($text, 'HYP Tweaks - dry run (no changes made)', 'OK', 'Information') | Out-Null
}

function Start-Apply {
    if (-not $script:IsAdmin) { Show-AdminNeeded; return }
    if ($script:Pending.Count -eq 0) { return }

    $items = @()
    foreach ($id in @($script:Pending.Keys)) {
        $items += [pscustomobject]@{ Id = [string]$id; Apply = [bool]$script:Pending[$id] }
    }
    if ($items.Count -eq 0) { return }

    $remaining = Get-ApplyAllowance
    if ($remaining -ge 0 -and (Get-PendingNewApplies) -gt $remaining) {
        Show-UpgradeDialog
        return
    }

    $enable = @($items | Where-Object { $_.Apply }).Count
    $revert = $items.Count - $enable
    $message = "Apply {0} change(s)?`n`n  enable / run : {1}`n  revert       : {2}`n`nYes    - create a System Restore point first, then apply`nNo     - apply without a restore point`nCancel - stop everything" -f $items.Count, $enable, $revert
    $result = [System.Windows.MessageBox]::Show($message, 'HYP Tweaks', 'YesNoCancel', 'Question')
    if ($result -ne 'Yes' -and $result -ne 'No') { return }

    Start-Worker -Items $items -Total $items.Count -RestoreFirst:($result -eq 'Yes') -Kind 'apply'
}

function Start-SingleAction([string]$id) {
    $tweak = $script:TweakById[$id]
    if (-not $tweak) { return }
    if (-not $script:IsAdmin) { Show-AdminNeeded; return }

    $message = $tweak.Name + "`n`n" + $tweak.Desc
    if ($tweak.Note) { $message += "`n`nNote: " + $tweak.Note }
    $result = [System.Windows.MessageBox]::Show($message, 'HYP Tweaks', 'OKCancel', 'Question')
    if ($result -ne 'OK') { return }

    Start-Worker -Items @([pscustomobject]@{ Id = $id; Apply = $true }) -Total 1 -Kind 'apply'
}

$script:BtnApply.Add_Click({ param($s, $e) Start-Apply })
$script:BtnPreview.Add_Click({ param($s, $e) Show-DryRun })

$script:BtnRevertAll.Add_Click({
    param($s, $e)
    if (-not $script:IsAdmin) { Show-AdminNeeded; return }
    $ids = @()
    foreach ($tweak in $script:Tweaks) {
        if ($tweak.Mode -eq 'run') { continue }
        if (-not $script:State.ContainsKey($tweak.Id)) { continue }
        $ids += $tweak.Id
    }
    $ids = @($ids | Select-Object -Unique)
    if ($ids.Count -eq 0) {
        [System.Windows.MessageBox]::Show('Nothing recorded as applied right now.', 'HYP Tweaks') | Out-Null
        return
    }
    $result = [System.Windows.MessageBox]::Show(("Revert {0} previously applied tweak(s)?" -f $ids.Count), 'HYP Tweaks', 'YesNo', 'Question')
    if ($result -ne 'Yes') { return }
    $items = @()
    foreach ($id in $ids) { $items += [pscustomobject]@{ Id = $id; Apply = $false } }
    Start-Worker -Items $items -Total $items.Count -Kind 'apply'
})

$script:BtnRestore.Add_Click({
    param($s, $e)
    if (-not $script:IsAdmin) { Show-AdminNeeded; return }
    $result = [System.Windows.MessageBox]::Show('Create a System Restore point now? This can take a minute.', 'HYP Tweaks', 'YesNo', 'Question')
    if ($result -ne 'Yes') { return }
    Start-Worker -Items @() -Total 0 -RestoreFirst -Kind 'restore'
})

$script:BtnLog.Add_Click({
    param($s, $e)
    if ($script:LogPanel.Visibility -eq 'Visible') {
        $script:LogPanel.Visibility = 'Collapsed'
        $s.Content = 'Log'
    }
    else {
        $script:LogPanel.Visibility = 'Visible'
        $s.Content = 'Hide log'
    }
})

$script:BtnClearLog.Add_Click({ param($s, $e) $script:LogBox.Clear() })

$script:BtnRelaunch.Add_Click({ param($s, $e) Relaunch-AsAdmin })
$script:BtnPro.Add_Click({ param($s, $e) Show-UpgradeDialog })

$script:BtnNavSettings.Add_Click({ param($s, $e) Show-Tab 'settings' })

$script:NavSettingsParts = New-NavRow ([string][char]0xE115) 'Settings'
$script:BtnNavSettings.Content = $script:NavSettingsParts.Row
$script:NavSettingsLabel = $script:NavSettingsParts.Label

# Hovering the rail widens it so each tab shows its icon and name.
$script:NavRail.Add_MouseEnter({ Set-NavExpanded $true })
$script:NavRail.Add_MouseLeave({ Set-NavExpanded $false })
$script:BtnFilters.Add_Click({ param($s, $e) Toggle-ToolsPanel })

# ---------------------------------------------------------- input handlers ---

$script:NavList.Add_SelectionChanged({
    param($s, $e)
    if ($script:SuppressNavEvent) { return }
    if ($null -eq $s.SelectedItem) { return }
    $newCat = [string]$s.SelectedItem.Tag
    if ($script:CurrentCat -ne $newCat) { $script:CurrentGroup = 'All' }
    $script:CurrentCat = $newCat
    if ($script:ActiveTab -eq 'settings') { Show-Tab 'tweaks' }
    if ($script:UiInitialized) { Refresh-Cards }
})

$script:CardsScroll.Add_SizeChanged({ param($s, $e) Update-CardsWidth })

Connect-SmoothScroll $script:CardsScroll
Connect-SmoothScroll $script:SettingsScroll

$script:SearchBox.Add_TextChanged({
    param($s, $e)
    $script:Search = [string]$s.Text
    $script:SearchPlaceholder.Visibility = if ($s.Text.Length -eq 0) { 'Visible' } else { 'Collapsed' }
    if ($script:UiInitialized) { Refresh-Cards }
})

$script:ChkHideRisky.Add_Click({
    param($s, $e)
    $script:HideRisky = [bool]$s.IsChecked
    if ($script:UiInitialized) { Refresh-Cards }
})

function Set-PendingForVisible([bool]$target) {
    $blocked = 0
    foreach ($tweak in Get-FilteredTweaks) {
        if (-not (Set-Pending $tweak.Id $target -Quiet)) { $blocked++ }
    }
    Refresh-Cards
    Update-Footer
    if ($blocked -gt 0) { Show-UpgradeDialog }
}

$script:BtnSelectAll.Add_Click({ param($s, $e) Set-PendingForVisible $true })
$script:BtnSelectNone.Add_Click({ param($s, $e) Set-PendingForVisible $false })

# --------------------------------------------------------- window chrome -----

$script:DragArea.Add_MouseLeftButtonDown({
    param($s, $e)
    try { $script:Window.DragMove() } catch { }
})

$script:BtnMin.Add_Click({ param($s, $e) $script:Window.WindowState = 'Minimized' })
$script:BtnMax.Add_Click({
    param($s, $e)
    if ($script:Window.WindowState -eq 'Maximized') { $script:Window.WindowState = 'Normal' }
    else { $script:Window.WindowState = 'Maximized' }
})
$script:BtnClose.Add_Click({ param($s, $e) $script:Window.Close() })

# --------------------------------------------------------- process tools -----

function Update-ProcessList {
    $rows = @(Get-Process -ErrorAction SilentlyContinue |
        Sort-Object -Property WorkingSet64 -Descending |
        Select-Object -First 250 |
        ForEach-Object {
            [pscustomobject]@{
                Name     = $_.ProcessName
                Id       = $_.Id
                RAM      = [math]::Round($_.WorkingSet64 / 1MB, 1)
                Priority = [string]$_.PriorityClass
            }
        })
    $script:ProcList.ItemsSource = $rows
}

function Set-ProcPriority([string]$priority) {
    $selected = $script:ProcList.SelectedItem
    if (-not $selected) { $script:ProcStatus.Text = 'Select a process in the list first.'; return }
    try {
        $proc = Get-Process -Id $selected.Id -ErrorAction Stop
        $proc.PriorityClass = [System.Diagnostics.ProcessPriorityClass]$priority
        $script:ProcStatus.Text = ("{0} (PID {1}) is now {2}" -f $selected.Name, $selected.Id, $priority)
        Update-ProcessList
    }
    catch {
        $script:ProcStatus.Text = ('Could not change priority: ' + $_.Exception.Message)
    }
}

function Apply-ProcAffinity {
    $selected = $script:ProcList.SelectedItem
    if (-not $selected) { $script:ProcStatus.Text = 'Select a process in the list first.'; return }
    $mask = [int64]0
    $chosen = 0
    for ($i = 0; $i -lt $script:CpuBoxes.Count; $i++) {
        if ($script:CpuBoxes[$i].IsChecked) {
            $mask = $mask -bor ([int64]1 -shl $i)
            $chosen++
        }
    }
    if ($chosen -eq 0) { $script:ProcStatus.Text = 'Pick at least one CPU core.'; return }
    try {
        $proc = Get-Process -Id $selected.Id -ErrorAction Stop
        $proc.ProcessorAffinity = [IntPtr]$mask
        $script:ProcStatus.Text = ("{0} pinned to {1} core(s)" -f $selected.Name, $chosen)
    }
    catch {
        $script:ProcStatus.Text = ('Could not set affinity: ' + $_.Exception.Message)
    }
}

function Show-ProcessTools {
    $win = New-Object System.Windows.Window
    $win.Title = 'HYP Tweaks - process priority and affinity'
    $win.Width = 840
    $win.Height = 620
    $win.Background = Get-ThemeBrush 'Bg'
    $win.Foreground = Get-ThemeBrush 'Text'
    $win.FontFamily = $script:AppFont
    $win.WindowStartupLocation = 'CenterOwner'
    $win.Owner = $script:Window

    $root = New-Object System.Windows.Controls.Grid
    $rowA = New-Object System.Windows.Controls.RowDefinition
    $rowA.Height = [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star)
    $rowB = New-Object System.Windows.Controls.RowDefinition
    $rowB.Height = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    $rowC = New-Object System.Windows.Controls.RowDefinition
    $rowC.Height = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
    [void]$root.RowDefinitions.Add($rowA)
    [void]$root.RowDefinitions.Add($rowB)
    [void]$root.RowDefinitions.Add($rowC)

    $list = New-Object System.Windows.Controls.ListView
    $list.Background = Get-ThemeBrush 'Card'
    $list.Foreground = Get-ThemeBrush 'Text'
    $list.BorderBrush = Get-ThemeBrush 'CardBorder'
    $list.Margin = [System.Windows.Thickness]::new(16, 16, 16, 10)
    $view = New-Object System.Windows.Controls.GridView
    foreach ($def in @(@('Process', 'Name', 300), @('PID', 'Id', 70), @('RAM MB', 'RAM', 90), @('Priority', 'Priority', 150))) {
        $col = New-Object System.Windows.Controls.GridViewColumn
        $col.Header = $def[0]
        $col.Width = [double]$def[2]
        $col.DisplayMemberBinding = New-Object System.Windows.Data.Binding -ArgumentList $def[1]
        [void]$view.Columns.Add($col)
    }
    $list.View = $view
    [System.Windows.Controls.Grid]::SetRow($list, 0)
    [void]$root.Children.Add($list)
    $script:ProcList = $list

    $controls = New-Object System.Windows.Controls.StackPanel
    $controls.Margin = [System.Windows.Thickness]::new(16, 0, 16, 8)
    [System.Windows.Controls.Grid]::SetRow($controls, 1)
    [void]$root.Children.Add($controls)

    $prioLabel = New-Object System.Windows.Controls.TextBlock
    $prioLabel.Text = 'PRIORITY'
    $prioLabel.FontSize = 10
    $prioLabel.Foreground = Get-ThemeBrush 'TextDim'
    $prioLabel.Margin = [System.Windows.Thickness]::new(2, 0, 0, 6)
    [void]$controls.Children.Add($prioLabel)

    $prioRow = New-Object System.Windows.Controls.WrapPanel
    [void]$controls.Children.Add($prioRow)
    foreach ($def in @(@('Idle', 'Idle'), @('Below normal', 'BelowNormal'), @('Normal', 'Normal'), @('Above normal', 'AboveNormal'), @('High', 'High'), @('Realtime', 'RealTime'))) {
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $script:Window.FindResource('Btn')
        $b.Content = $def[0]
        $b.Tag = $def[1]
        $b.Margin = [System.Windows.Thickness]::new(0, 0, 6, 6)
        $b.Add_Click({ param($s, $e) Set-ProcPriority ([string]$s.Tag) })
        [void]$prioRow.Children.Add($b)
    }
    $refresh = New-Object System.Windows.Controls.Button
    $refresh.Style = $script:Window.FindResource('Ghost')
    $refresh.Content = 'Refresh list'
    $refresh.Margin = [System.Windows.Thickness]::new(8, 0, 0, 6)
    $refresh.Add_Click({ param($s, $e) Update-ProcessList })
    [void]$prioRow.Children.Add($refresh)

    $affLabel = New-Object System.Windows.Controls.TextBlock
    $affLabel.Text = 'CPU AFFINITY'
    $affLabel.FontSize = 10
    $affLabel.Foreground = Get-ThemeBrush 'TextDim'
    $affLabel.Margin = [System.Windows.Thickness]::new(2, 10, 0, 6)
    [void]$controls.Children.Add($affLabel)

    $cpuRow = New-Object System.Windows.Controls.WrapPanel
    [void]$controls.Children.Add($cpuRow)
    $script:CpuBoxes = @()
    $cpuCount = [Math]::Min(64, [Environment]::ProcessorCount)
    for ($i = 0; $i -lt $cpuCount; $i++) {
        $cb = New-Object System.Windows.Controls.CheckBox
        $cb.Style = $script:Window.FindResource('Chip')
        $cb.Content = [string]$i
        $cb.IsChecked = $true
        $cb.Margin = [System.Windows.Thickness]::new(0, 0, 5, 6)
        [void]$cpuRow.Children.Add($cb)
        $script:CpuBoxes += $cb
    }

    $applyRow = New-Object System.Windows.Controls.StackPanel
    $applyRow.Orientation = 'Horizontal'
    $applyRow.Margin = [System.Windows.Thickness]::new(0, 8, 0, 0)
    [void]$controls.Children.Add($applyRow)

    $applyAff = New-Object System.Windows.Controls.Button
    $applyAff.Style = $script:Window.FindResource('BtnPrimary')
    $applyAff.Content = 'Apply affinity to selected process'
    $applyAff.Add_Click({ param($s, $e) Apply-ProcAffinity })
    [void]$applyRow.Children.Add($applyAff)

    $allCores = New-Object System.Windows.Controls.Button
    $allCores.Style = $script:Window.FindResource('Ghost')
    $allCores.Content = 'All cores'
    $allCores.Margin = [System.Windows.Thickness]::new(8, 0, 0, 0)
    $allCores.Add_Click({
        param($s, $e)
        foreach ($cb in $script:CpuBoxes) { $cb.IsChecked = $true }
        Apply-ProcAffinity
    })
    [void]$applyRow.Children.Add($allCores)

    $script:ProcStatus = New-Object System.Windows.Controls.TextBlock
    $script:ProcStatus.FontSize = 11
    $script:ProcStatus.Foreground = Get-ThemeBrush 'TextSoft'
    $script:ProcStatus.Margin = [System.Windows.Thickness]::new(18, 0, 16, 16)
    $script:ProcStatus.Text = 'Pick a process, then a priority or a core mask. RealTime can freeze the machine - use with care.'
    [System.Windows.Controls.Grid]::SetRow($script:ProcStatus, 2)
    [void]$root.Children.Add($script:ProcStatus)

    $win.Content = $root
    Update-ProcessList
    [void]$win.ShowDialog()
}

$script:BtnProcess.Add_Click({ param($s, $e) Show-ProcessTools })

# --------------------------------------------------------------------------------
# updates
# One request to the GitHub releases API after the window is up. Nothing about the
# machine is sent. "UpdatesDisabled": true in settings.json turns it off, and a
# version the user said no to is remembered in "SkippedUpdate" so it is not asked
# again. A declined offer, a failed request or an offline machine all stay silent.
# --------------------------------------------------------------------------------

$script:UpdateRepo    = 'HYPTWEAKS/hyp-tweaks'
$script:UpdateApiUrl  = 'https://api.github.com/repos/' + $script:UpdateRepo + '/releases/latest'
$script:UpdateStage   = 'idle'      # idle | checking | downloading
$script:UpdateJob     = $null
$script:UpdateRelease = $null
$script:UpdateFile    = $null
$script:UpdateTimer   = $null
$script:UpdateTicks   = 0
$script:UpdateManual  = $false
$script:UpdateStatusText = $null
$script:UpdateStatusMessage = ''

function ConvertTo-AppVersion([string]$text) {
    $clean = [string]$text
    if (-not $clean) { return $null }
    $clean = $clean.Trim()
    if ($clean.StartsWith('v') -or $clean.StartsWith('V')) { $clean = $clean.Substring(1) }
    if ($clean -match '^\d+(\.\d+){0,3}') { $clean = $Matches[0] }
    try { return [version]$clean } catch { return $null }
}

function Start-UpdateCheck([switch]$Force) {
    if ($script:SelfTest -or $script:UpdateStage -ne 'idle') { return }
    # A check the user asked for from Settings ignores the disabled switch in settings.json.
    if (-not $Force) {
        $disabled = [string](Get-UiSetting 'UpdatesDisabled' $false)
        if ($disabled -eq 'True' -or $disabled -eq 'true') { return }
    }
    $script:UpdateStage = 'checking'
    $script:UpdateJob = Start-Job -Name 'hyp-update-check' -ArgumentList @($script:UpdateApiUrl, ('HYP-Tweaks/' + $script:AppVersion)) -ScriptBlock {
        param($url, $agent)
        try {
            $ProgressPreference = 'SilentlyContinue'
            $headers = @{ 'User-Agent' = $agent; 'Accept' = 'application/vnd.github+json' }
            $release = Invoke-RestMethod -Uri $url -Headers $headers -TimeoutSec 15
            $asset = @($release.assets | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1)
            [pscustomobject]@{
                Tag       = [string]$release.tag_name
                Notes     = [string]$release.body
                AssetUrl  = if ($asset.Count -gt 0) { [string]$asset[0].browser_download_url } else { '' }
                AssetName = if ($asset.Count -gt 0) { [string]$asset[0].name } else { '' }
                Error     = ''
            }
        }
        catch {
            [pscustomobject]@{ Tag = ''; Notes = ''; AssetUrl = ''; AssetName = ''; Error = $_.Exception.Message }
        }
    }
}

# The Settings tab shows the outcome of the last check, so it can also be run by hand
# without restarting the app.
function Set-UpdateStatus([string]$text) {
    $script:UpdateStatusMessage = $text
    try {
        if ($script:UpdateStatusText) { $script:UpdateStatusText.Text = $text }
    }
    catch { }
}

function Request-UpdateCheck {
    if ($script:SelfTest) { return }
    if ($script:UpdateJob -or $script:UpdateStage -ne 'idle') {
        Set-UpdateStatus 'A check is already running...'
        return
    }
    $script:UpdateManual = $true
    Set-UpdateStatus 'Checking github.com for a newer release...'
    Start-UpdateCheck -Force
    if (-not $script:UpdateJob) {
        $script:UpdateManual = $false
        Set-UpdateStatus 'The update check could not start.'
    }
}

# Decides what the release the check returned means for this copy. Kept apart from
# the window so the decision can be exercised without showing a dialog. A check the
# user asked for still offers a version they passed on earlier.
function Get-UpdateDecision($release, [switch]$IgnoreSkipped) {
    if (-not $release) { return @{ Action = 'none'; Reason = 'the check returned nothing' } }
    if ($release.Error) { return @{ Action = 'none'; Reason = ('the check failed: ' + $release.Error) } }
    # Tags arrive as v1.0.0; the log lines add their own v, so strip it once here.
    $label = 'v' + ([string]$release.Tag).Trim().TrimStart('v', 'V')
    $latest = ConvertTo-AppVersion $release.Tag
    $current = ConvertTo-AppVersion $script:AppVersion
    if (-not $latest -or -not $current) {
        return @{ Action = 'none'; Reason = ('could not read the versions (latest "{0}", current "{1}")' -f $release.Tag, $script:AppVersion); Warn = $true }
    }
    if ($latest -le $current) { return @{ Action = 'none'; Reason = ('{0} is the newest release' -f $label) } }
    if (-not $IgnoreSkipped -and [string](Get-UiSetting 'SkippedUpdate' '') -eq [string]$release.Tag) {
        return @{ Action = 'none'; Reason = ('{0} is available but was skipped' -f $label) }
    }
    if (-not $release.AssetUrl) { return @{ Action = 'none'; Reason = ('release {0} has no setup attached' -f $label); Warn = $true } }
    return @{ Action = 'offer'; Reason = ('{0} is available' -f $label) }
}

function Receive-UpdateJob {
    if (-not $script:UpdateJob) { return $null }
    if ($script:UpdateJob.State -eq 'Running' -or $script:UpdateJob.State -eq 'NotStarted') { return $null }
    $result = $null
    try { $result = @(Receive-Job -Job $script:UpdateJob -ErrorAction SilentlyContinue) | Select-Object -First 1 } catch { }
    try { Remove-Job -Job $script:UpdateJob -Force -ErrorAction SilentlyContinue } catch { }
    $script:UpdateJob = $null
    return $result
}

function Show-UpdatePrompt {
    $release = $script:UpdateRelease
    $tag = ([string]$release.Tag).Trim()
    $label = 'v' + $tag.TrimStart('v', 'V')
    $notes = ([string]$release.Notes).Replace("`r`n", "`n").Trim()
    if ($notes.Length -gt 1200) { $notes = $notes.Substring(0, 1200).TrimEnd() + ' ...' }

    $script:UpdatePromptAnswer = 'later'

    $win = New-Object System.Windows.Window
    $win.Title = 'HYP Tweaks - update available'
    $win.WindowStyle = 'None'
    $win.AllowsTransparency = $true
    $win.Background = [System.Windows.Media.Brushes]::Transparent
    $win.SizeToContent = 'Height'
    $win.Width = 560
    $win.ResizeMode = 'NoResize'
    $win.ShowInTaskbar = $false
    $win.WindowStartupLocation = 'CenterOwner'
    $win.FontFamily = $script:AppFont
    $win.Foreground = Get-ThemeBrush 'Text'

    # The dialog borrows the main window's styles and theme brushes, so it looks like
    # a part of the app instead of a system message box.
    if ($script:Window) {
        $win.Owner = $script:Window
        foreach ($key in @($script:Window.Resources.Keys)) {
            try { $win.Resources[$key] = $script:Window.Resources[$key] } catch { }
        }
    }

    $frame = New-Object System.Windows.Controls.Grid
    $frame.Margin = [System.Windows.Thickness]::new(18)

    $shell = New-Object System.Windows.Controls.Border
    $shell.CornerRadius = [System.Windows.CornerRadius]::new(14)
    $shell.BorderThickness = [System.Windows.Thickness]::new(1)
    $shell.BorderBrush = Get-ThemeBrush 'CardBorder'
    $shell.Background = New-BackgroundBrush $script:Themes[$script:ThemeName]
    $shadow = New-Object System.Windows.Media.Effects.DropShadowEffect
    $shadow.BlurRadius = 28
    $shadow.ShadowDepth = 0
    $shadow.Opacity = 0.55
    $shadow.Color = [System.Windows.Media.Colors]::Black
    $shell.Effect = $shadow
    $shell.Add_MouseLeftButtonDown({ param($s, $e) try { ([System.Windows.Window]::GetWindow($s)).DragMove() } catch { } })
    [void]$frame.Children.Add($shell)
    $win.Content = $frame

    $rows = New-Object System.Windows.Controls.StackPanel
    $shell.Child = $rows

    $head = New-Object System.Windows.Controls.Grid
    $head.Margin = [System.Windows.Thickness]::new(22, 20, 16, 0)

    $badge = New-Object System.Windows.Controls.Border
    $badge.CornerRadius = [System.Windows.CornerRadius]::new(5)
    $badge.Padding = [System.Windows.Thickness]::new(9, 4, 9, 4)
    $badge.Background = Get-ThemeBrush 'AccentSoft'
    $badge.BorderBrush = Get-ThemeBrush 'AccentBorder'
    $badge.BorderThickness = [System.Windows.Thickness]::new(1)
    $badge.HorizontalAlignment = 'Left'
    $badge.VerticalAlignment = 'Center'
    $badgeText = New-Object System.Windows.Controls.TextBlock
    $badgeText.Text = 'UPDATE AVAILABLE'
    $badgeText.FontSize = 10
    $badgeText.FontWeight = 'SemiBold'
    $badgeText.Foreground = Get-ThemeBrush 'Accent'
    $badge.Child = $badgeText

    $close = New-Object System.Windows.Controls.Button
    if ($win.TryFindResource('WinBtn')) { $close.Style = $win.FindResource('WinBtn') }
    $close.Content = [char]0x2715
    $close.Width = 34
    $close.Height = 30
    $close.HorizontalAlignment = 'Right'
    $close.VerticalAlignment = 'Center'
    $close.ToolTip = 'Not now'
    $close.Add_Click({ param($s, $e) ([System.Windows.Window]::GetWindow($s)).Close() })

    [void]$head.Children.Add($badge)
    [void]$head.Children.Add($close)
    [void]$rows.Children.Add($head)

    $title = New-Object System.Windows.Controls.TextBlock
    $title.Text = ('HYP Tweaks {0} is available' -f $label)
    $title.FontSize = 19
    $title.FontWeight = 'SemiBold'
    $title.Foreground = Get-ThemeBrush 'Text'
    $title.TextWrapping = 'Wrap'
    $title.Margin = [System.Windows.Thickness]::new(22, 14, 22, 0)
    [void]$rows.Children.Add($title)

    $sub = New-Object System.Windows.Controls.TextBlock
    $sub.Text = ('You are running v{0}. Installing the update keeps your settings and revert history.' -f $script:AppVersion)
    $sub.FontSize = 12
    $sub.Foreground = Get-ThemeBrush 'TextSoft'
    $sub.TextWrapping = 'Wrap'
    $sub.LineHeight = 19
    $sub.Margin = [System.Windows.Thickness]::new(22, 6, 22, 0)
    [void]$rows.Children.Add($sub)

    if ($notes) {
        $noteBox = New-Object System.Windows.Controls.Border
        $noteBox.CornerRadius = [System.Windows.CornerRadius]::new(10)
        $noteBox.BorderThickness = [System.Windows.Thickness]::new(1)
        $noteBox.BorderBrush = Get-ThemeBrush 'CardBorder'
        $noteBox.Background = Get-ThemeBrush 'LogBg'
        $noteBox.Padding = [System.Windows.Thickness]::new(14, 12, 14, 12)
        $noteBox.Margin = [System.Windows.Thickness]::new(22, 16, 22, 0)

        $scroll = New-Object System.Windows.Controls.ScrollViewer
        $scroll.MaxHeight = 210
        $scroll.VerticalScrollBarVisibility = 'Auto'
        $scroll.HorizontalScrollBarVisibility = 'Disabled'
        $noteText = New-Object System.Windows.Controls.TextBlock
        $noteText.Text = $notes
        $noteText.FontSize = 11.5
        $noteText.Foreground = Get-ThemeBrush 'TextSoft'
        $noteText.TextWrapping = 'Wrap'
        $noteText.LineHeight = 18
        $scroll.Content = $noteText
        $noteBox.Child = $scroll
        [void]$rows.Children.Add($noteBox)
    }

    $foot = New-Object System.Windows.Controls.Grid
    $foot.Margin = [System.Windows.Thickness]::new(22, 18, 22, 20)

    $hint = New-Object System.Windows.Controls.TextBlock
    $hint.Text = 'The window closes while the setup runs and reopens afterwards.'
    $hint.FontSize = 11
    $hint.Foreground = Get-ThemeBrush 'TextDim'
    $hint.TextWrapping = 'Wrap'
    $hint.MaxWidth = 250
    $hint.VerticalAlignment = 'Center'
    $hint.HorizontalAlignment = 'Left'
    [void]$foot.Children.Add($hint)

    $btns = New-Object System.Windows.Controls.StackPanel
    $btns.Orientation = 'Horizontal'
    $btns.HorizontalAlignment = 'Right'
    $btns.VerticalAlignment = 'Center'

    $later = New-Object System.Windows.Controls.Button
    if ($win.TryFindResource('Btn')) { $later.Style = $win.FindResource('Btn') }
    $later.Content = 'Later'
    $later.MinWidth = 82
    $later.Margin = [System.Windows.Thickness]::new(0, 0, 8, 0)
    $later.Add_Click({ param($s, $e) $script:UpdatePromptAnswer = 'later'; ([System.Windows.Window]::GetWindow($s)).Close() })

    $go = New-Object System.Windows.Controls.Button
    if ($win.TryFindResource('BtnPrimary')) { $go.Style = $win.FindResource('BtnPrimary') }
    $go.Content = 'Update now'
    $go.MinWidth = 118
    $go.Add_Click({ param($s, $e) $script:UpdatePromptAnswer = 'yes'; ([System.Windows.Window]::GetWindow($s)).Close() })

    [void]$btns.Children.Add($later)
    [void]$btns.Children.Add($go)
    [void]$foot.Children.Add($btns)
    [void]$rows.Children.Add($foot)

    $win.Add_KeyDown({
        param($s, $e)
        if ($e.Key -eq 'Escape') { $script:UpdatePromptAnswer = 'later'; $s.Close() }
        elseif ($e.Key -eq 'Return') { $script:UpdatePromptAnswer = 'yes'; $s.Close() }
    })
    $win.Add_Loaded({ param($s, $e) try { $s.Activate() } catch { } })

    [void]$win.ShowDialog()

    if ($script:UpdatePromptAnswer -ne 'yes') {
        Save-UiSetting 'SkippedUpdate' $tag
        Add-LogLine ('Update {0} skipped - not offered again.' -f $tag)
        return
    }
    Start-UpdateDownload
}

function Start-UpdateDownload {
    $release = $script:UpdateRelease
    $name = [string]$release.AssetName
    if (-not $name) { $name = 'HYP-Tweaks-Setup.exe' }
    $target = Join-Path $env:TEMP $name
    if (Test-Path -LiteralPath $target) { try { Remove-Item -LiteralPath $target -Force -ErrorAction Stop } catch { } }
    $script:UpdateStage = 'downloading'
    Add-LogLine ('Downloading {0} from {1}' -f $release.Tag, $release.AssetUrl)
    try { $script:StatusText.Text = ('Downloading update {0}...' -f $release.Tag) } catch { }
    $script:UpdateJob = Start-Job -Name 'hyp-update-download' -ArgumentList @([string]$release.AssetUrl, $target, ('HYP-Tweaks/' + $script:AppVersion)) -ScriptBlock {
        param($url, $path, $agent)
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $url -OutFile $path -Headers @{ 'User-Agent' = $agent } -UseBasicParsing -TimeoutSec 900
            [pscustomobject]@{ Path = $path; Error = '' }
        }
        catch {
            [pscustomobject]@{ Path = ''; Error = $_.Exception.Message }
        }
    }
}

function Install-Update {
    $setup = $script:UpdateFile
    $tag = [string]$script:UpdateRelease.Tag
    $dir = Split-Path -Parent $PSScriptRoot
    # Current installations ship the native HYP Tweaks.exe; older ones only had the .cmd.
    $launcher = Join-Path $dir 'HYP Tweaks.exe'
    if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) { $launcher = Join-Path $dir 'HYP Tweaks.cmd' }
    $inPlace = Test-Path -LiteralPath $launcher -PathType Leaf

    # The setup overwrites the files this window is still using, so it runs from a
    # detached helper that waits for this process to exit, installs silently and
    # then opens the app again through the usual launcher.
    $helper = Join-Path $env:TEMP ('hyp-update-{0}.ps1' -f [guid]::NewGuid().ToString('N'))
    $body = @(
        '$ErrorActionPreference = ''SilentlyContinue''',
        ('Wait-Process -Id {0} -Timeout 180' -f $PID),
        'Start-Sleep -Milliseconds 900',
        ('$setup = ''{0}''' -f $setup),
        ('$dest = ''{0}''' -f $dir)
    )
    if ($inPlace) {
        $body += 'Start-Process -FilePath $setup -ArgumentList @(''/S'', ''/D'', ([char]34 + $dest + [char]34)) -Wait'
    }
    else {
        $body += 'Start-Process -FilePath $setup -ArgumentList @(''/S'') -Wait'
    }
    $body += 'if (Test-Path -LiteralPath $setup) { Remove-Item -LiteralPath $setup -Force }'
    if ($inPlace) {
        $body += ('if (Test-Path -LiteralPath ''{0}'') {{ Start-Process -FilePath ''{0}'' }}' -f $launcher)
    }

    try {
        Set-Content -LiteralPath $helper -Value $body -Encoding UTF8
        Start-Process powershell -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $helper + '"')) -WindowStyle Hidden
    }
    catch {
        Write-AppLog ('could not start the updater: ' + $_.Exception.Message) 'Error'
        [System.Windows.MessageBox]::Show(('The update could not be started. Run it by hand: ' + $setup), 'HYP Tweaks', 'OK', 'Warning') | Out-Null
        return
    }
    Add-LogLine ('Installing {0} - the window closes now and reopens when it is done.' -f $tag)
    $script:Window.Close()
    [Environment]::Exit(0)
}

function Step-UpdateCheck {
    if (-not $script:UpdateJob) { return }
    $result = Receive-UpdateJob
    if ($null -eq $result) { return }

    if ($script:UpdateStage -eq 'checking') {
        $script:UpdateStage = 'idle'
        $manual = $script:UpdateManual
        $script:UpdateManual = $false
        $decision = Get-UpdateDecision $result -IgnoreSkipped:$manual
        $status = [string]$decision.Reason
        if ($decision.Reason -like 'the check failed*') { $status = 'The check failed. Check your connection and try again.' }
        elseif ($status) { $status = $status.Substring(0, 1).ToUpperInvariant() + $status.Substring(1) }
        Set-UpdateStatus $status
        if ($decision.Action -ne 'offer') {
            if ($decision.Warn) { Write-AppLog ('update check: ' + $decision.Reason) 'Warn' }
            else { Write-AppLog ('update check: ' + $decision.Reason) }
            return
        }
        Write-AppLog ('update check: ' + $decision.Reason)
        $script:UpdateRelease = $result
        try { Show-UpdatePrompt } catch { Write-AppLog ('update prompt failed: ' + $_.Exception.Message + ' @line ' + $_.InvocationInfo.ScriptLineNumber) 'Error' }
        return
    }

    if ($script:UpdateStage -eq 'downloading') {
        $script:UpdateStage = 'idle'
        $path = [string]$result.Path
        if ($result.Error -or -not $path -or -not (Test-Path -LiteralPath $path)) {
            $why = 'the file did not arrive'
            if ($result.Error) { $why = [string]$result.Error }
            Write-AppLog ('update download failed: ' + $why) 'Error'
            Update-Footer
            [System.Windows.MessageBox]::Show(("The update could not be downloaded.`n`n{0}`n`nYou can install it by hand from the releases page." -f $why), 'HYP Tweaks - update failed', 'OK', 'Warning') | Out-Null
            return
        }
        $script:UpdateFile = $path
        Install-Update
    }
}

function Start-UpdateWatcher {
    if ($script:UpdateTimer) { return }
    $script:UpdateTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:UpdateTimer.Interval = [TimeSpan]::FromSeconds(1)
    $script:UpdateTimer.Add_Tick({
        $script:UpdateTicks++
        if ($script:UpdateTicks -eq 3) { Start-UpdateCheck }
        Step-UpdateCheck
    })
    $script:UpdateTimer.Start()
}

# ------------------------------------------------------------------- boot ----

function Initialize-AfterShow {
    if ($script:UiInitialized) { return }
    $script:StatusContext = Get-StatusContext
    $script:UiInitialized = $true
    Update-CardsWidth
    Start-CardWarmup
    Update-Footer
    Update-DiscordBadge
    if (-not $SelfTest) { Start-UpdateWatcher }
    if (-not $SelfTest) { Start-DiscordPresence }
}

Apply-Theme $script:ThemeName
Show-Tab 'tweaks'
Rebuild-Nav
Update-EditionPanel
Update-DiscordBadge
Update-Footer
Add-LogLine ('HYP Tweaks v{0} - log file: {1}' -f $script:AppVersion, $script:LogPath)
if (-not $script:IsAdmin) {
    Add-LogLine 'Running without administrator rights: tweaks can be browsed and planned but not applied.'
}
if ($script:AppFont -eq 'Segoe UI') {
    Add-LogLine 'Outfit font files are missing from app\fonts; the window is using Segoe UI. Reinstall the app folder to restore them.'
}
if ($script:AppEdition -eq 'pro' -and -not (Test-ProBuild)) {
    Add-LogLine ('Pro build without a working licence ({0}) - running as the free edition. Machine id: {1}' -f (Read-AppLicense).Reason, (Get-MachineId))
}

if ($SelfTest) {
    $script:BuildSynchronous = $true
    Initialize-AfterShow

    $problems = @()
    $ids = @{}
    $validKinds = @('reg', 'service', 'task', 'cmd', 'ps', 'appx', 'nic', 'iface', 'bcd', 'timer', 'plan')
    foreach ($t in $script:Tweaks) {
        if ($ids.ContainsKey($t.Id)) { $problems += "duplicate id: $($t.Id)" } else { $ids[$t.Id] = $true }
        if (-not $t.Name -or -not $t.Cat -or $t.Ops.Count -eq 0) { $problems += "incomplete tweak: $($t.Id)" }
        if ($script:Categories.Key -notcontains $t.Cat) { $problems += "unknown category '$($t.Cat)' on $($t.Id)" }
        if ($t.Cat -eq 'Hardware' -and -not $t.Group) { $problems += "hardware tweak without a group: $($t.Id)" }
        if ($t.Group -and $t.Cat -ne 'Hardware') { $problems += "group on a non-hardware tweak: $($t.Id)" }
        foreach ($op in $t.Ops) {
            if ($validKinds -notcontains [string]$op.Kind) { $problems += "bad op kind '$($op.Kind)' on $($t.Id)" }
        }
    }
    # Exercise the Hardware sub-tabs: build the tab row, then filter by one group.
    $script:CurrentCat = 'Hardware'
    $script:CurrentGroup = 'All'
    Refresh-Cards
    $hwAll = @(Get-VisibleCards).Count
    $hwTabCount = $script:HardwareTabs.Children.Count
    $hwSpecs = $script:HardwareSpecsPanel.Children.Count
    $hwTabBefore = $script:HardwareTabs.Children[0]
    $script:CurrentGroup = 'GPU'
    Refresh-Cards
    $hwGpu = @(Get-VisibleCards).Count
    $hwTabReused = [object]::ReferenceEquals($hwTabBefore, $script:HardwareTabs.Children[0])
    Write-Host ('hardware tabs: {0} buttons | reused on sub-tab click: {1}' -f $script:HardwareTabs.Children.Count, $hwTabReused)
    if (-not $hwTabReused) { $problems += 'hardware sub-tab row was rebuilt on a click' }
    $script:CurrentGroup = 'All'
    $script:CurrentCat = 'All'
    Refresh-Cards
    $hwTotal = @($script:Tweaks | Where-Object { $_.Cat -eq 'Hardware' }).Count
    Write-Host ('hardware: {0} cards | sub-tabs: {1} | GPU filter: {2} | specs: {3}' -f $hwAll, $hwTabCount, $hwGpu, $hwSpecs)
    if ($hwAll -ne $hwTotal) { $problems += 'hardware card count mismatch' }
    if ($hwTabCount -lt 2) { $problems += 'hardware sub-tabs did not render' }
    if ($hwGpu -lt 1) { $problems += 'hardware GPU filter returned nothing' }
    if ($hwSpecs -lt 3) { $problems += 'hardware spec strip did not render' }

    # Exercise the hover-expanding overlay rail, its labels and its animation.
    $navColumnBefore = [double]$script:NavCol.Width.Value
    Set-NavExpanded $true
    $navOpen = [double]$script:NavAnimTo
    $navShown = @($script:NavLabels | Where-Object { $null -ne $_ -and $_.Visibility -eq 'Visible' }).Count
    $navLayer = [System.Windows.Controls.Panel]::GetZIndex($script:NavRail)
    Set-NavExpanded $false
    $navShut = [double]$script:NavAnimTo
    $navHidden = @($script:NavLabels | Where-Object { $null -ne $_ -and $_.Visibility -eq 'Visible' }).Count
    $navColumnAfter = [double]$script:NavCol.Width.Value
    $navWidest = 0
    foreach ($label in $script:NavLabels) {
        if ($null -eq $label) { continue }
        $w = Measure-NavText ([string]$label.Text)
        if ($w -gt $navWidest) { $navWidest = $w; $widestName = $label.Text }
    }
    Write-Host ('nav overlay: {0}px -> {1}px | names: {2} -> {3} | widest name: {4} ({5}px) | column: {6}px | layer: {7}' -f $navShut, $navOpen, $navShown, $navHidden, $widestName, [int][Math]::Ceiling($navWidest), $navColumnAfter, $navLayer)
    if (($navWidest + 56 + 12) -gt $navOpen) { $problems += 'widest nav name does not fit inside the opened rail' }
    if ($navOpen -le $navShut) { $problems += 'nav overlay never opened wider' }
    if ($navShown -lt 2) { $problems += 'nav names did not appear when opened' }
    if ($navHidden -ne 0) { $problems += 'nav names stayed visible when the rail closed' }
    if ($navColumnBefore -ne 56 -or $navColumnAfter -ne 56) { $problems += 'nav overlay moved the content column' }
    if ($navLayer -lt 1) { $problems += 'nav overlay is not layered above the cards' }

    # Switching tabs must hand over prebuilt cards and never rebuild them.
    $reused = @($script:CardsPanel.Children | Where-Object {
        $null -ne $_ -and $_.Visibility -eq 'Visible' -and $script:CardCache.ContainsKey([string]$_.Tag) -and [object]::ReferenceEquals($script:CardCache[[string]$_.Tag], $_)
    }).Count
    $visibleNow = @(Get-VisibleCards).Count
    $probeSize = New-Object System.Windows.Size([double]900, [double]::PositiveInfinity)
    $script:CurrentCat = 'Privacy'
    Refresh-Cards
    $script:CardsPanel.Measure($probeSize)
    $privacyHeight = [int]$script:CardsPanel.DesiredSize.Height
    $privacyVisible = @(Get-VisibleCards).Count
    $script:CurrentCat = 'All'
    Refresh-Cards
    $script:CardsPanel.Measure($probeSize)
    $allHeight = [int]$script:CardsPanel.DesiredSize.Height

    # Real cost of a tab click: the switch plus the layout it forces, measured in
    # a shown but off-screen window so the numbers match what a user feels.
    $switchTimes = @()
    $worstSwitch = 0
    try {
        $script:Window.WindowStartupLocation = 'Manual'
        $script:Window.ShowInTaskbar = $false
        $script:Window.Left = -20000
        $script:Window.Top = -20000
        $script:Window.Show()
        $script:Window.UpdateLayout()
        foreach ($key in @('Privacy', 'All', 'Services', 'Gaming', 'Hardware', 'Interface', 'Maintenance', 'Debloat', 'Network')) {
            $switchWatch = [System.Diagnostics.Stopwatch]::StartNew()
            $script:CurrentCat = $key
            $script:CurrentGroup = 'All'
            Refresh-Cards
            $script:Window.UpdateLayout()
            $switchWatch.Stop()
            $ms = [int]$switchWatch.Elapsed.TotalMilliseconds
            if ($ms -gt $worstSwitch) { $worstSwitch = $ms }
            $switchTimes += ('{0}={1}ms' -f $key, $ms)
        }
        $script:CurrentCat = 'All'
        Refresh-Cards
        $script:Window.UpdateLayout()
    }
    catch { $switchTimes += ('layout test skipped: ' + $_.Exception.Message) }
    Write-Host ('loading: {0} cards cached | visible: {1} | reused: {2} | overlay: {3} | height Privacy {4}px vs All {5}px' -f $script:CardCache.Count, $visibleNow, $reused, $script:LoadingOverlay.Visibility, $privacyHeight, $allHeight)
    Write-Host ('tab switch (with layout): {0} | worst: {1} ms' -f ($switchTimes -join ', '), $worstSwitch)
    if ($script:CardCache.Count -ne $script:Tweaks.Count) { $problems += 'not every tweak has a prebuilt card' }
    if ($null -eq $script:HardwareSpecsCache) { $problems += 'the loading screen did not preload the hardware spec strip' }
    if ($script:LoadingOverlay.Visibility -ne 'Collapsed') { $problems += 'the loading screen never closed' }
    if ($null -eq $script:FactText -or -not $script:FactText.Text) { $problems += 'the loading screen shows no fact or tip' }
    if ($script:LoadingNotes.Count -lt 6) { $problems += 'the loading screen has too few facts and tips' }
    if ([System.Windows.Controls.Panel]::GetZIndex($script:LoadingOverlay) -lt 2) { $problems += 'the loading screen does not sit above the nav rail' }
    if ([int]$script:LoadingOverlay.GetValue([System.Windows.Controls.Grid]::ColumnSpanProperty) -lt 2) { $problems += 'the loading screen does not cover the nav rail' }
    if ($reused -ne $visibleNow) { $problems += 'tab switch rebuilt cards instead of reusing the cache' }
    if ($visibleNow -ne $script:Tweaks.Count) { $problems += 'All tab does not show every card' }
    $privacyTotal = @($script:Tweaks | Where-Object { $_.Cat -eq 'Privacy' }).Count
    if ($privacyVisible -ne $privacyTotal) { $problems += ('Privacy tab shows {0} cards instead of {1}' -f $privacyVisible, $privacyTotal) }
    if ($privacyHeight -lt 100 -or $privacyHeight -ge $allHeight) { $problems += 'hidden cards still take up grid space' }
    if ($switchTimes.Count -ne 9) { $problems += 'tab switches were not measured with layout' }
    # The budget scales with the catalog: with 600+ cards a switch lays out a
    # whole category, and anything under a fifth of a second still reads instant.
    if ($worstSwitch -gt 200) { $problems += ('a tab switch took {0} ms with layout' -f $worstSwitch) }

    # A theme switch must not reopen the loading screen: the cards are rebuilt
    # silently and swapped in, so no second 'preparing tabs' pass happens.
    $themeBefore = $script:ThemeName
    $otherTheme = [string](@($script:ThemeOrder | Where-Object { $_ -ne $themeBefore }) | Select-Object -First 1)
    $probeId = [string]$script:Tweaks[0].Id
    $cardsBefore = $script:CardCache.Count
    $themeWatch = [System.Diagnostics.Stopwatch]::StartNew()
    try { Set-ThemeFromUi $otherTheme } catch { $problems += ('theme switch failed: ' + $_.Exception.Message) }
    $themeWatch.Stop()
    $themeMs = [int]$themeWatch.Elapsed.TotalMilliseconds
    $overlayAfterTheme = [string]$script:LoadingOverlay.Visibility
    $cacheAfter = $script:CardCache.Count
    $warmLeft = ($null -ne $script:NextCache -or ($null -ne $script:WarmTimer -and $script:WarmTimer.IsEnabled))
    $probeCard = $script:CardCache[$probeId]
    $wantColor = [System.Windows.Media.ColorConverter]::ConvertFromString([string]$script:Themes[$otherTheme]['Card'])
    $recolored = ($null -ne $probeCard -and $probeCard.Background.Color.ToString() -eq $wantColor.ToString())
    try { Set-ThemeFromUi $themeBefore } catch { }
    $restored = ($script:ThemeName -eq $themeBefore)
    Write-Host ('theme switch: {0} -> {1} in {2} ms | cards: {3} | recoloured: {4} | warm left: {5} | overlay: {6}' -f $themeBefore, $otherTheme, $themeMs, $cacheAfter, $recolored, $warmLeft, $overlayAfterTheme)
    if ($cacheAfter -ne $cardsBefore) { $problems += 'theme switch changed the card count' }
    if (-not $recolored) { $problems += 'theme switch left the cards on the old theme' }
    if ($warmLeft) { $problems += 'the silent card swap never finished' }
    if ($overlayAfterTheme -ne 'Collapsed') { $problems += 'theme switch reopened the loading screen' }
    if (-not $restored) { $problems += 'theme switch did not restore the original theme' }
    if ($themeMs -gt 5000) { $problems += ('a theme switch took {0} ms' -f $themeMs) }
    # The Vice City themes swap the header mark and the window icon for the sunset tile.
    $viceImage = Get-ViceBrandImage
    if ($null -eq $viceImage) {
        $problems += 'the Vice City brand image (app\brand-vice.png) is missing'
    }
    else {
        try { Set-ThemeFromUi 'Vice City' } catch { $problems += ('Vice City theme switch failed: ' + $_.Exception.Message) }
        $viceOn = ([object]::ReferenceEquals($script:BrandIcon.Source, $viceImage) -and
                   [object]::ReferenceEquals($script:Window.Icon, $viceImage) -and
                   $script:BrandIconFrame.BorderThickness.Left -eq 0)
        try { Set-ThemeFromUi 'Dark' } catch { }
        $viceOff = ([object]::ReferenceEquals($script:BrandIcon.Source, $script:DefaultBrandImage) -and
                    [object]::ReferenceEquals($script:Window.Icon, $script:DefaultBrandImage) -and
                    $script:BrandIconFrame.BorderThickness.Left -eq 1)
        if ($themeBefore -ne 'Dark') { try { Set-ThemeFromUi $themeBefore } catch { } }
        Write-Host ('vice brand icon: swapped: {0} | restored: {1}' -f $viceOn, $viceOff)
        if (-not $viceOn) { $problems += 'the Vice City theme did not swap the brand icon' }
        if (-not $viceOff) { $problems += 'leaving Vice City did not restore the brand icon' }
    }
    $toggleCount = @($script:Tweaks | Where-Object { $_.Mode -ne 'run' }).Count
    $withSwitch = 0
    $withCard = 0
    foreach ($t in $script:Tweaks) {
        $parts = Get-CardParts ([string]$t.Id)
        if ($null -eq $parts) { continue }
        $withCard++
        if ($null -ne $parts.Switch) { $withSwitch++ }
    }
    if ($withSwitch -ne $toggleCount) { $problems += 'theme switch lost switch references' }
    if ($withCard -ne $script:Tweaks.Count) { $problems += 'theme switch lost card references' }

    # In the real app the rebuild is asynchronous: drive the dispatcher and
    # check that the swap lands, the overlay stays shut and tabs still switch.
    $asyncOverlay = ''
    $asyncSwapDone = $false
    $asyncTabsOk = $false
    $asyncCache = 0
    $asyncMs = -1
    $script:BuildSynchronous = $false
    try {
        $asyncTheme = [string](@($script:ThemeOrder | Where-Object { $_ -ne $script:ThemeName }) | Select-Object -First 1)
        $asyncWatch = [System.Diagnostics.Stopwatch]::StartNew()
        Set-ThemeFromUi $asyncTheme
        $asyncOverlay = [string]$script:LoadingOverlay.Visibility
        $script:CurrentCat = 'Gaming'
        Refresh-Cards
        $asyncTabsOk = (@(Get-VisibleCards).Count -gt 0)
        $script:CurrentCat = 'All'
        Refresh-Cards
        $script:AsyncFrame = New-Object System.Windows.Threading.DispatcherFrame
        $script:AsyncGuard = [System.Diagnostics.Stopwatch]::StartNew()
        $script:AsyncTimer = New-Object System.Windows.Threading.DispatcherTimer
        $script:AsyncTimer.Interval = [TimeSpan]::FromMilliseconds(25)
        $script:AsyncTimer.Add_Tick({
            if ($null -eq $script:NextCache -or $script:AsyncGuard.Elapsed.TotalSeconds -gt 40) { $script:AsyncFrame.Continue = $false }
        })
        $script:AsyncTimer.Start()
        [System.Windows.Threading.Dispatcher]::PushFrame($script:AsyncFrame)
        $script:AsyncTimer.Stop()
        $asyncWatch.Stop()
        $asyncMs = [int]$asyncWatch.Elapsed.TotalMilliseconds
        $asyncSwapDone = ($null -eq $script:NextCache)
        $asyncCache = $script:CardCache.Count
    }
    catch { $problems += ('async theme switch failed: ' + $_.Exception.Message) }
    finally { $script:BuildSynchronous = $true }
    try { Set-ThemeFromUi $themeBefore } catch { }
    Write-Host ('theme switch (async): {0} in {1} ms | swapped: {2} | cards: {3} | tabs switched: {4} | overlay: {5}' -f $themeBefore, $asyncMs, $asyncSwapDone, $asyncCache, $asyncTabsOk, $asyncOverlay)
    if (-not $asyncSwapDone) { $problems += 'the asynchronous card swap never finished' }
    if ($asyncCache -ne $script:Tweaks.Count) { $problems += 'the asynchronous swap left cards missing' }
    if (-not $asyncTabsOk) { $problems += 'tabs did not switch while the theme was rebuilding' }
    if ($asyncOverlay -ne 'Collapsed') { $problems += 'the async theme switch showed the loading screen' }
    $mountedNow = @($script:CardsPanel.Children | Where-Object {
        $null -ne $_ -and $_.Tag -and $script:CardCache.ContainsKey([string]$_.Tag) -and [object]::ReferenceEquals($script:CardCache[[string]$_.Tag], $_)
    }).Count
    if ($mountedNow -ne $script:Tweaks.Count) { $problems += ('the async swap left {0} old cards mounted' -f ($script:Tweaks.Count - $mountedNow)) }
    if ($script:ThemeName -ne $themeBefore) { $problems += 'the async theme switch did not restore the theme' }

    $groups = $script:Tweaks | Group-Object Cat | ForEach-Object { '{0}={1}' -f $_.Name, $_.Count }
    Write-Host ('tweaks: {0} | {1}' -f $script:Tweaks.Count, ($groups -join ', '))
    Write-Host ('categories: {0} | cards rendered: {1}' -f $script:Categories.Count, @(Get-VisibleCards).Count)
    Write-Host ('theme: {0} | admin: {1} | state file: {2}' -f $script:ThemeName, $script:IsAdmin, $script:StatePath)
    $edition = 'Free'
    if (Test-ProBuild) { $edition = 'Pro' }
    Write-Host ('edition: {0} | apply limit: {1} | used: {2} | remaining: {3} | licence: {4}' -f $edition, $script:FreeApplyLimit, (Get-UsedTweaks).Count, (Get-ApplyAllowance), (Read-AppLicense).Reason)
    if ($problems.Count -gt 0) {
        foreach ($p in $problems) { Write-Host ('PROBLEM: ' + $p) }
        $script:Window.Close()
        [Environment]::Exit(1)
    }
    Write-Host 'SELFTEST OK'
    $script:Window.Close()
    [Environment]::Exit(0)
}

if (-not $SelfTest) {
    if (-not (Test-DiscordMembership)) {
        if (-not (Show-DiscordGate)) {
            [Environment]::Exit(0)
        }
    }
}

$script:Window.Add_ContentRendered({ Initialize-AfterShow })
[void]$script:Window.ShowDialog()
Stop-DiscordPresence
