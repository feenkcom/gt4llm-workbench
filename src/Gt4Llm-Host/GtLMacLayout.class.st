"
I am the layout of GT on macOS.

The VM is inside GlamorousToolkit.app (Contents/MacOS/GlamorousToolkit-cli), release assets are named `MacOS-<architecture>`, and the installer's target is `<architecture>-apple-darwin`; the architecture is the host's ({{gtMethod:GtLHost>>#architecture}}).
"
Class {
	#name : 'GtLMacLayout',
	#superclass : 'GtLInstallationLayout',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'names' }
GtLMacLayout >> installerTarget [
	^ self host architecture , '-apple-darwin'
]

{ #category : 'names' }
GtLMacLayout >> releasePlatformName [
	^ 'MacOS-' , self host architecture
]

{ #category : 'paths' }
GtLMacLayout >> vmExecutableIn: anInstallationDirectory [
	^ anInstallationDirectory / 'GlamorousToolkit.app' / 'Contents' / 'MacOS'
		/ 'GlamorousToolkit-cli'
]
