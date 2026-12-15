"
I stand for the GtLStartupRun class of a session image's workbench code from before code versions: I answer only loadedCodeDigest (nil for the image's own code, the digest of the code a manager pushed). The load decisions of GtLCodeSync are evaluated with me, with GtLFakeVersionedImageRunClass, or with nil for an image without workbench code.
"
Class {
	#name : 'GtLFakeImageRunClass',
	#superclass : 'Object',
	#instVars : [
		'loadedCodeDigest'
	],
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeImageRunClass class >> ownCode [
	^ self new
]

{ #category : 'instance creation' }
GtLFakeImageRunClass class >> pushedWithDigest: aDigest [
	^ self new setLoadedCodeDigest: aDigest
]

{ #category : 'accessing' }
GtLFakeImageRunClass >> loadedCodeDigest [
	^ loadedCodeDigest
]

{ #category : 'initialization' }
GtLFakeImageRunClass >> setLoadedCodeDigest: aDigest [
	loadedCodeDigest := aDigest
]
