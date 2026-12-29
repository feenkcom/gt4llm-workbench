"
I stand for the {{gtClass:GtLAgentImageStartup}} class of an agent image whose workbench code has a code version.

{{gtMethod:GtLFakeVersionedImageRunClass class>>#version:}} makes the image's own code of that version, {{gtMethod:GtLFakeVersionedImageRunClass class>>#version:loadedWithDigest:}} code it loaded from a workbench image: older than the workbench image's, the same, or newer (a GT release with newer workbench code). I answer codeVersion and loadedCodeDigest, as the real class does. The users are those of my superclass {{gtClass:GtLFakeImageRunClass}}.
"
Class {
	#name : 'GtLFakeVersionedImageRunClass',
	#superclass : 'GtLFakeImageRunClass',
	#instVars : [
		'codeVersion'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Support',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeVersionedImageRunClass class >> version: anInteger [
	^ self new setCodeVersion: anInteger
]

{ #category : 'instance creation' }
GtLFakeVersionedImageRunClass class >> version: anInteger loadedWithDigest: aDigest [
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
