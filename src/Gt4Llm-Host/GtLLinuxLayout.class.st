"
I am the layout of GT on Linux, as the release zip is expected to be: no Linux machine has checked it.

The VM is in bin/, release assets are named `Linux-<architecture>`, and the installer's target is `<architecture>-unknown-linux-gnu`; the architecture is the host's ({{gtMethod:GtLHost>>#architecture}}).
"
Class {
	#name : 'GtLLinuxLayout',
	#superclass : 'GtLInstallationLayout',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'names' }
GtLLinuxLayout >> installerTarget [
	^ self host architecture , '-unknown-linux-gnu'
]

{ #category : 'names' }
GtLLinuxLayout >> releasePlatformName [
	^ 'Linux-' , self host architecture
]

{ #category : 'paths' }
GtLLinuxLayout >> vmExecutableIn: anInstallationDirectory [
	^ anInstallationDirectory / 'bin' / 'GlamorousToolkit-cli'
]
