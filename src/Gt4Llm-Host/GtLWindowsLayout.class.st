"
I am the layout of GT on Windows, as far as its names are known.

Release assets are named `Windows-<architecture>` and the VM programs are GlamorousToolkit-cli.exe and GlamorousToolkit.exe. Starting the VM is not built, so the VM path refuses with the host's reason ({{gtMethod:GtLInstallationLayout>>#vmExecutableIn:}}).
"
Class {
	#name : 'GtLWindowsLayout',
	#superclass : 'GtLInstallationLayout',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'names' }
GtLWindowsLayout >> releasePlatformName [
	^ 'Windows-' , self host architecture
]

{ #category : 'names' }
GtLWindowsLayout >> vmExecutableNames [
	^ #('GlamorousToolkit-cli.exe' 'GlamorousToolkit.exe')
]
