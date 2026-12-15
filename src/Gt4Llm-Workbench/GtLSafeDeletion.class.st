"
I delete a tree without following links: a symbolic link is removed as a link (File deleteFile:), never its target; FileReference>>delete would rmdir a directory link and isDirectory follows links.
"
Class {
	#name : 'GtLSafeDeletion',
	#superclass : 'Object',
	#instVars : [
		'count',
		'links'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLSafeDeletion >> count [
	^ count ifNil: [ 0 ]
]

{ #category : 'deleting' }
GtLSafeDeletion >> delete: aFileReference [
	(self isLink: aFileReference)
		ifTrue: [ File deleteFile: aFileReference fullName.
			links := self links + 1.
			^ count := self count + 1 ].
	aFileReference isDirectory
		ifTrue: [ aFileReference children do: [ :each | self delete: each ] ].
	aFileReference delete.
	count := self count + 1
]

{ #category : 'deleting' }
GtLSafeDeletion >> deleteTree: aDirectory [
	aDirectory exists
		ifTrue: [ self delete: aDirectory.
			GtLCurrentStepRecord value
				ifNotNil: [ :aRecord | aRecord changedFile: aDirectory by: #deleted ] ].
	^ self count
]

{ #category : 'testing' }
GtLSafeDeletion >> isLink: aFileReference [
	^ aFileReference isSymlink
]

{ #category : 'accessing' }
GtLSafeDeletion >> links [
	^ links ifNil: [ 0 ]
]
