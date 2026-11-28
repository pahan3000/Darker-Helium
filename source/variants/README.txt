Theme variants
==============
The theme in the parent folder is the default "Darker Helium" (blue accent).

Every sub-folder here is an extra variant. Its files are copied OVER the default
theme when packing, so a variant only needs the files that differ (including its
own theme.yaml with a different Id and Name so it installs next to the default).

  variants/oled/   Darker Helium OLED - true black, neutral gray, light accent

Build (from the theme folder):
  .\pack-theme.ps1                 -> dist\Darker_Helium_1.0.0.pthm + dist\Darker_Helium_OLED_1.0.0.pthm
  .\pack-theme.ps1 -Variant oled   -> only the OLED package
  .\pack-theme.ps1 -Variant default

Add a new variant: create variants\<name>\ and put the changed files + a
theme.yaml (new Id, new Name) in it. If you edit the layout/logic of a file that
a variant overrides, apply the same edit in the variant's copy.
