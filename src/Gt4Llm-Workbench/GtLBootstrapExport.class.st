"
I am the immutable Tonel export of the code a fresh session image loads (exports/<digest>/): written once to a temporary folder and renamed; the digest changes when the code changes.
"
Class {
	#name : 'GtLBootstrapExport',
	#superclass : 'Object',
	#instVars : [
		'packageNames',
		'exportsDirectory',
		'digest',
		'exporter'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLBootstrapExport class >> packageNames: aCollection exportsDirectory: aDirectory exporter: aPackageExporter [
	^ self new
		setPackageNames: aCollection
		exportsDirectory: aDirectory
		exporter: aPackageExporter
]

{ #category : 'accessing' }
GtLBootstrapExport >> digest [
	^ digest
]

{ #category : 'accessing' }
GtLBootstrapExport >> directory [
	^ exportsDirectory / digest
]

{ #category : 'exporting' }
GtLBootstrapExport >> ensureExported [
	"Exports are immutable and named by the digest of their contents: an image that starts later never sees a half-written or changed export. The exporter keeps the files of unchanged code in memory, so an export that is there already costs nothing."

	| theExport aTemporary |
	theExport := exporter exportOf: packageNames.
	digest := theExport second.
	self directory exists ifTrue: [ ^ self directory ].
	exportsDirectory ensureCreateDirectory.
	aTemporary := exportsDirectory / ('.export-' , UUID new asString36).
	aTemporary ensureCreateDirectory.
	theExport first
		keysAndValuesDo: [ :aPath :aContents | 
			| aFile |
			aFile := aTemporary resolveString: aPath.
			aFile parent ensureCreateDirectory.
			aFile writeStreamDo: [ :aStream | aStream nextPutAll: aContents ] ].
	self directory exists
		ifTrue: [ GtLSafeDeletion new deleteTree: aTemporary.
			^ self directory ].
	[ aTemporary renameTo: digest ]
		on: Error
		do: [ :anError | GtLSafeDeletion new deleteTree: aTemporary ].
	^ self directory
]

{ #category : 'accessing' }
GtLBootstrapExport >> packageNames [
	^ packageNames
]

{ #category : 'printing' }
GtLBootstrapExport >> printOn: aStream [
	aStream
		nextPutAll: 'Export of ';
		nextPutAll: (', ' join: packageNames);
		nextPutAll: ' ';
		nextPutAll: (digest ifNil: [ '(not exported)' ])
]

{ #category : 'initialization' }
GtLBootstrapExport >> setPackageNames: aCollection exportsDirectory: aDirectory exporter: aPackageExporter [
	packageNames := aCollection asArray.
	exportsDirectory := aDirectory.
	exporter := aPackageExporter
]
