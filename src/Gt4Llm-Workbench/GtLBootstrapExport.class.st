"
I am the Tonel export of the code a fresh agent image loads, in a folder named by the digest of its contents under the root's `exports/` folder.

The startup script makes me from the spec's bootstrap packages ({{gtClass:GtLStartupScript}}), and {{gtMethod:GtLBootstrapExport>>#ensureExported}} writes me: once, into a temporary folder that is then renamed, so an image never sees a half-written export, and an export that is there already costs nothing. An export never changes: changed code has another digest, so another folder. The package exporter gives the files ({{gtClass:GtLPackageExporter}}) and the host writes them.
"
Class {
	#name : 'GtLBootstrapExport',
	#superclass : 'Object',
	#instVars : [
		'packageNames',
		'exportsDirectory',
		'digest',
		'exporter',
		'host'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLBootstrapExport class >> packageNames: aCollection exportsDirectory: aDirectory exporter: aPackageExporter host: aHost [
	"aHost writes the export."

	^ self new
		setPackageNames: aCollection
		exportsDirectory: aDirectory
		exporter: aPackageExporter
		host: aHost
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
	"Exports are immutable and named by the digest of their contents: an image that starts later never sees a half-written or changed export. The exporter keeps the files of unchanged code in memory, so an export that is there already costs nothing. A rename that fails because another image renamed its export of the same digest first is that export; any other failure is an error."

	| theExport aTemporary |
	theExport := exporter exportOf: packageNames.
	digest := theExport second.
	self directory exists ifTrue: [ ^ self directory ].
	aTemporary := exportsDirectory / ('.export-' , UUID new asString36).
	host ensureFolder: aTemporary.
	theExport first
		keysAndValuesDo: [ :aPath :aContents | host write: aContents to: (aTemporary resolveString: aPath) ].
	self directory exists
		ifTrue: [ host deleteTree: aTemporary.
			^ self directory ].
	[ host rename: aTemporary to: self directory ]
		on: Error
		do: [ :anError | 
			host deleteTree: aTemporary.
			self directory exists ifFalse: [ anError pass ] ].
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
GtLBootstrapExport >> setPackageNames: aCollection exportsDirectory: aDirectory exporter: aPackageExporter host: aHost [
	packageNames := aCollection asArray.
	exportsDirectory := aDirectory.
	exporter := aPackageExporter.
	host := aHost
]
