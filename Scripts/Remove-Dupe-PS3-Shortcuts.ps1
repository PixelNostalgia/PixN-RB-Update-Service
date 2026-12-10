# Extension to keep (876)
$ExtRetain = ".psn"

# Path
$Directory = "..\..\roms\ps3"

# Get files to keep
$FilesToKeep = Get-ChildItem -Path $Directory -Filter *$ExtRetain

# Delete duplicates with different extension
ForEach ($File in $FilesToKeep) {
    Get-ChildItem -Path $Directory | Where {$_.BaseName -eq $File.BaseName -and $_.Extension -ne $ExtRetain} | Remove-Item -Force
}