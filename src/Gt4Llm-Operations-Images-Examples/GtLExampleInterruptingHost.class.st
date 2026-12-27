"
I am a fake host that stops or disturbs file changes at moments an example chooses.

With me an example makes a delete stop at a file of a given name, as a locked file or a crash of the image stops it ({{gtMethod:GtLExampleInterruptingHost>>#refuse:then:}}, through {{gtClass:GtLExampleRefusingDeletion}}), runs an action of its own after a rename, after a delete or while a folder is measured ({{gtMethod:GtLExampleInterruptingHost>>#afterRename:}}, {{gtMethod:GtLExampleInterruptingHost>>#afterDelete:}}, {{gtMethod:GtLExampleInterruptingHost>>#whenMeasuring:}}), or makes the volume full, which refuses the temporary file of every atomic write ({{gtMethod:GtLExampleInterruptingHost>>#beFull:}}), or refuses every write, also one in place ({{gtMethod:GtLExampleInterruptingHost>>#beReadOnly:}}). Otherwise I am a {{gtClass:GtLFakeHost}}. {{gtClass:GtLInstallReleaseRepairExamples}} uses me for deletes and moves to the trash that are cut half way, and for deletes on a full volume.
"
Class {
	#name : 'GtLExampleInterruptingHost',
	#superclass : 'GtLFakeHost',
	#instVars : [
		'refusedName',
		'refusalAction',
		'renameAction',
		'measureAction',
		'isFull',
		'deleteAction',
		'isReadOnly'
	],
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'scripting' }
GtLExampleInterruptingHost >> afterDelete: aBlock [
	"aBlock runs with the file of each delete (deleteTree:) once it is done; nil runs none."

	deleteAction := aBlock
]

{ #category : 'scripting' }
GtLExampleInterruptingHost >> afterRename: aBlock [
	renameAction := aBlock
]

{ #category : 'accessing' }
GtLExampleInterruptingHost >> beFull: aBoolean [
	"A full volume refuses the temporary file of every atomic write."

	isFull := aBoolean
]

{ #category : 'accessing' }
GtLExampleInterruptingHost >> beReadOnly: aBoolean [
	"A folder that cannot be written, or a volume too full for even a new empty file, refuses every write, also one in place (overwriteJson:in:)."

	isReadOnly := aBoolean
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> bytesIn: aLocation [
	measureAction ifNotNil: [ :aBlock | aBlock value ].
	^ super bytesIn: aLocation
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> deleteTree: aLocation [
	| aResult |
	aResult := refusedName
			ifNil: [ super deleteTree: aLocation ]
			ifNotNil: [ self
					change: #deleteTree
					with: {aLocation printString}
					do: [ (GtLExampleRefusingDeletion refusing: refusedName then: refusalAction)
							deleteTree: (self fileAt: aLocation);
							yourself ] ].
	deleteAction ifNotNil: [ :aBlock | aBlock value: (self fileAt: aLocation) ].
	^ aResult
]

{ #category : 'testing' }
GtLExampleInterruptingHost >> isFull [
	^ isFull == true
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> overwriteJson: aDictionary in: aLocation [
	isReadOnly == true
		ifTrue: [ ^ FileWriteError signal: (self fileAt: aLocation) fullName ].
	^ super overwriteJson: aDictionary in: aLocation
]

{ #category : 'scripting' }
GtLExampleInterruptingHost >> refuse: aName then: aBlock [
	"A delete stops at a file named aName: aBlock runs, then the delete fails as on a locked file. nil deletes again."

	refusedName := aName.
	refusalAction := aBlock
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> rename: aLocation to: anotherLocation [
	| aResult |
	aResult := super rename: aLocation to: anotherLocation.
	renameAction ifNotNil: [ :aBlock | aBlock value ].
	^ aResult
]

{ #category : 'scripting' }
GtLExampleInterruptingHost >> whenMeasuring: aBlock [
	"aBlock runs before each read of the bytes of a tree (bytesIn:)."

	measureAction := aBlock
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> write: aString to: aLocation [
	(isFull == true or: [ isReadOnly == true ])
		ifTrue: [ ^ FileWriteError signal: (self fileAt: aLocation) fullName , '.tmp' ].
	^ super write: aString to: aLocation
]

{ #category : 'locations' }
GtLExampleInterruptingHost >> writeJson: aDictionary to: aLocation [
	(isFull == true or: [ isReadOnly == true ])
		ifTrue: [ ^ FileWriteError signal: (self fileAt: aLocation) fullName , '.tmp' ].
	^ super writeJson: aDictionary to: aLocation
]
