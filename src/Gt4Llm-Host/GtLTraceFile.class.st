"
I am a file or a folder that a step changed: its path and the kind of change (written, created, deleted, moved to a trash folder).

{{gtClass:GtLAtomicFile}} and {{gtClass:GtLSafeDeletion}} add me to the record of the step that runs ({{gtClass:GtLCurrentStepRecord}}), and a consumer may add me for its own changes ({{gtMethod:GtLStepRecord>>#changedFile:by:}}).
"
Class {
	#name : 'GtLTraceFile',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'path',
		'change'
	],
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLTraceFile class >> path: aFileReference change: aSymbol [
	^ self new setPath: aFileReference fullName change: aSymbol
]

{ #category : 'accessing' }
GtLTraceFile >> change [
	^ change
]

{ #category : 'accessing' }
GtLTraceFile >> description [
	^ change , ' ' , path
]

{ #category : 'converting' }
GtLTraceFile >> detailDictionary [
	^ OrderedDictionary new
		at: 'change' put: change;
		at: 'path' put: path;
		yourself
]

{ #category : 'accessing' }
GtLTraceFile >> kindLabel [
	^ 'file'
]

{ #category : 'accessing' }
GtLTraceFile >> path [
	^ path
]

{ #category : 'converting' }
GtLTraceFile >> restoreDetailFrom: aDictionary [
	path := aDictionary at: 'path' ifAbsent: [ '' ].
	change := (aDictionary at: 'change' ifAbsent: [ 'written' ]) asSymbol
]

{ #category : 'initialization' }
GtLTraceFile >> setPath: aString change: aSymbol [
	path := aString.
	change := aSymbol
]
