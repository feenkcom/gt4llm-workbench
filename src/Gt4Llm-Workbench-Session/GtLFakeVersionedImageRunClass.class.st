"
I stand for the GtLStartupRun class of a session image whose workbench code has a code version: an image of the manager's version, an older one, or a newer one (a GT release with newer workbench code).
"
Class {
	#name : 'GtLFakeVersionedImageRunClass',
	#superclass : 'GtLFakeImageRunClass',
	#instVars : [
		'codeVersion'
	],
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeVersionedImageRunClass class >> version: anInteger [
	^ self new setCodeVersion: anInteger
]

{ #category : 'instance creation' }
GtLFakeVersionedImageRunClass class >> version: anInteger pushedWithDigest: aDigest [
	^ (self version: anInteger)
		setLoadedCodeDigest: aDigest;
		yourself
]

{ #category : 'accessing' }
GtLFakeVersionedImageRunClass >> codeVersion [
	^ codeVersion
]

{ #category : 'initialization' }
GtLFakeVersionedImageRunClass >> setCodeVersion: anInteger [
	codeVersion := anInteger
]
