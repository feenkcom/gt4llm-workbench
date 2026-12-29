"
I delete a file or a folder tree without following links: a symbolic link is removed as a link, never its target, also when it is the root of the tree or names nothing.

{{gtMethod:GtLSafeDeletion>>#deleteTree:}} answers how many entries it removed and notes the delete in the record of the step that runs ({{gtClass:GtLCurrentStepTrace}}). A delete the system refuses fails with its likely reason (a locked file, a folder that is not writable, a folder a process still writes into) instead of Pharo's general text. Through a host, {{gtMethod:GtLHost>>#deleteTree:}} uses me behind its gate; used directly I am below it.
"
Class {
	#name : 'GtLSafeDeletion',
	#superclass : 'Object',
	#instVars : [
		'count',
		'links'
	],
	#category : 'Gt4Llm-Host-Files',
	#package : 'Gt4Llm-Host',
	#tag : 'Files'
}

{ #category : 'accessing' }
GtLSafeDeletion >> count [
	^ count ifNil: [ 0 ]
]

{ #category : 'deleting' }
GtLSafeDeletion >> delete: aFileReference [
	(self isLink: aFileReference)
		ifTrue: [ self remove: aFileReference by: [ File deleteFile: aFileReference fullName ].
			links := self links + 1.
			^ count := self count + 1 ].
	aFileReference isDirectory
		ifTrue: [ aFileReference children do: [ :each | self delete: each ] ].
	self remove: aFileReference by: [ aFileReference delete ].
	count := self count + 1
]

{ #category : 'deleting' }
GtLSafeDeletion >> deleteTree: aDirectory [
	"A link at the root is deleted too when it names nothing: exists follows the link."

	(aDirectory exists or: [ self isLink: aDirectory ])
		ifTrue: [ self delete: aDirectory.
			GtLCurrentStepTrace value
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

{ #category : 'deleting' }
GtLSafeDeletion >> refusalCauseOf: aFileReference [
	"Its entries are deleted before a folder: a folder that has entries again when its own delete is refused was refilled by a process that still writes into it. Else the system refused the delete."

	^ ((self isLink: aFileReference) not
		and: [ aFileReference isDirectory and: [ aFileReference hasChildren ] ])
		ifTrue: [ 'it has entries again: a process still writes into it' ]
		ifFalse: [ 'the system refused it (permission denied: the file is locked, its folder is not writable, or the volume is read-only)' ]
]

{ #category : 'deleting' }
GtLSafeDeletion >> remove: aFileReference by: aBlock [
	"A delete the system refuses says why it can be refused on a disk, never Pharo's 'Check the file is not open': a file that is still there was refused, one that went meanwhile is deleted (refusalCauseOf:)."

	aBlock
		on: FileException , FileSystemError , PrimitiveFailed
		do: [ :anError | 
			(aFileReference exists or: [ self isLink: aFileReference ])
				ifTrue: [ ^ self
						error: 'could not delete ' , aFileReference fullName , ': '
								, (self refusalCauseOf: aFileReference) ] ]
]
