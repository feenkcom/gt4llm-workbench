"
I am the step of a local build that builds the image into the installation folder with gt-installer.

I perform through the image source ({{gtMethod:GtLLocalBuildImageSource>>#buildFor:step:}}): the installer runs as a long command my step owns, so a cancel stops it with its children. I need the host intent #localBuild. My persisted type is build.runInstaller.
"
Class {
	#name : 'GtLRunInstallerAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRunInstallerAction class >> hostIntent [
	^ #localBuild
]

{ #category : 'declaring' }
GtLRunInstallerAction class >> jsonType [
	^ 'build.runInstaller'
]

{ #category : 'accessing' }
GtLRunInstallerAction >> intent [
	^ 'builds the image into the installation folder (long)'
]

{ #category : 'running' }
GtLRunInstallerAction >> performIn: aContext [
	^ self imageSource buildFor: (self workSessionIn: aContext) step: aContext
]
