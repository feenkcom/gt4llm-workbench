"
I stand for the GtLStartupRun class of an agent image whose workbench code has no code version, as code from before code versions.

I answer only loadedCodeDigest: nil for the image's own code ({{gtMethod:GtLFakeImageRunClass class>>#ownCode}}), the digest of the code it loaded from a workbench image otherwise ({{gtMethod:GtLFakeImageRunClass class>>#loadedWithDigest:}}). A code policy's load decision, which asks the image's run class respondsTo: #codeVersion, counts me as code version 0. My subclass {{gtClass:GtLFakeVersionedImageRunClass}} adds a code version.

{{gtClass:GtLCodePolicyExamples}} evaluates the load decisions with us (or with nil for an image without workbench code); the code policy examples of Gt4Llm-Workbench-Examples and its fake workbench processes use us too.
"
Class {
	#name : 'GtLFakeImageRunClass',
	#superclass : 'Object',
	#instVars : [
		'loadedCodeDigest'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Support',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeImageRunClass class >> loadedWithDigest: aDigest [
	^ self new setLoadedCodeDigest: aDigest
]

{ #category : 'instance creation' }
GtLFakeImageRunClass class >> ownCode [
	^ self new
]

{ #category : 'accessing' }
GtLFakeImageRunClass >> loadedCodeDigest [
	^ loadedCodeDigest
]

{ #category : 'initialization' }
GtLFakeImageRunClass >> setLoadedCodeDigest: aDigest [
	loadedCodeDigest := aDigest
]
