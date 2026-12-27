"
I am the layout of a GT installation on a host's system: where its VM is and how GT names its downloads.

I answer the command-line VM of an installation ({{gtMethod:GtLInstallationLayout>>#vmExecutableIn:}}), whether a program is a GT VM ({{gtMethod:GtLInstallationLayout>>#isVmExecutableName:}}, which tells the processes of an image from other processes), the platform part of a release asset's name and the target part of the installer's name. Here only the names of the VM programs are known: everything else refuses with the host's reason. {{gtClass:GtLMacLayout}}, {{gtClass:GtLLinuxLayout}} and {{gtClass:GtLWindowsLayout}} know their systems.
"
Class {
	#name : 'GtLInstallationLayout',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'names' }
GtLInstallationLayout >> installerTarget [
	"The target part of the name of the GT installer of a local build: gt-installer-<this>."

	^ self refused: #downloadRelease
]

{ #category : 'testing' }
GtLInstallationLayout >> isVmExecutableName: aString [
	"Whether a process's executable is a GT VM: its file name is the one of the installation's VM, or of the VM with a window."

	^ self vmExecutableNames includes: aString
]

{ #category : 'names' }
GtLInstallationLayout >> releasePlatformName [
	"The platform part of the name of a GT release asset: GlamorousToolkit-<this>-<tag>.zip."

	^ self refused: #downloadRelease
]

{ #category : 'paths' }
GtLInstallationLayout >> vmExecutableIn: anInstallationDirectory [
	"The command-line VM of the installation."

	^ self refused: #startImage
]

{ #category : 'names' }
GtLInstallationLayout >> vmExecutableNames [
	^ #('GlamorousToolkit-cli' 'GlamorousToolkit')
]
