"
I am one entry of a planned copy of an installation: a file or folder and how it is handled.

I hold the source, its path relative to the installation, and the handling: copied (#copy), linked (#link) or linked file by file (#perFileLink).

{{gtMethod:GtLCopyPlan>>#entriesFrom:leavingOut:}} makes me; the plan step of a copy gives my path and kind as its output, which the copy and the link steps read back ({{gtMethod:GtLCopyInstallationImageSource>>#entriesOf:for:}}).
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
