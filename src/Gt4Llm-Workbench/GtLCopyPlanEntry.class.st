"
I am one entry of a planned copy: the source file or folder, its path relative to the installation, and how it is handled (#copy, #link, #perFileLink).
"
Class {
	#name : 'GtLCopyPlanEntry',
	#superclass : 'Object',
	#instVars : [
		'source',
		'relativePath',
		'kind'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLCopyPlanEntry class >> source: aFileReference relativePath: aString kind: aSymbol [
	^ self new
		setSource: aFileReference
		relativePath: aString
		kind: aSymbol
]

{ #category : 'testing' }
GtLCopyPlanEntry >> isCopied [
	^ kind = #copy
]

{ #category : 'testing' }
GtLCopyPlanEntry >> isLinked [
	^ kind = #link
]

{ #category : 'testing' }
GtLCopyPlanEntry >> isLinkedPerFile [
	^ kind = #perFileLink
]

{ #category : 'accessing' }
GtLCopyPlanEntry >> kind [
	^ kind
]

{ #category : 'printing' }
GtLCopyPlanEntry >> printOn: aStream [
	aStream
		nextPutAll: kind;
		nextPutAll: ' ';
		nextPutAll: relativePath
]

{ #category : 'accessing' }
GtLCopyPlanEntry >> relativePath [
	^ relativePath
]

{ #category : 'initialization' }
GtLCopyPlanEntry >> setSource: aFileReference relativePath: aString kind: aSymbol [
	source := aFileReference.
	relativePath := aString.
	kind := aSymbol
]

{ #category : 'accessing' }
GtLCopyPlanEntry >> source [
	^ source
]

{ #category : 'accessing' }
GtLCopyPlanEntry >> targetIn: aDirectory [
	^ aDirectory resolveString: relativePath
]
