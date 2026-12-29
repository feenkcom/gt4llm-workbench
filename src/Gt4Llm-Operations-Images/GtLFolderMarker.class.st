"
I am the marker file of a folder that an action of the marker rule created.

The marker rule ({{gtClass:GtLMarkedFolderAction}}) lets an action make a folder, look at it again after a crash and undo it, without ever touching a folder it did not make. I am the file .folder-marker.json in the folder: the key of the action that made it ({{gtMethod:GtLAction>>#key}}), the operation that wrote me, and my state ({{gtMethod:GtLFolderMarker>>#state}}): inProgress while the folder is filled, complete once it is whole, deleting once its delete started. {{gtMethod:GtLFolderMarker class>>#in:on:}} reads the marker of a folder, or nil when it holds none. My file has a format, a record ({{gtMethod:GtLFolderMarker class>>#jsonFormat}}): a marker of a newer format is no marker for this code, so its folder counts as unmarked and is neither deleted nor overwritten.

{{gtMethod:GtLFolderMarker>>#deleteFolder:on:}} is the one delete of the rule: I am written as deleting first, then every other entry goes, and I go last, so a delete that stops half way leaves a folder that says so, which the next run or Undo finishes. A folder that cannot be marked is not deleted; on a volume too full for an atomic write I am written in place. Links are removed as links.
"
Class {
	#name : 'GtLFolderMarker',
	#superclass : 'Object',
	#instVars : [
		'key',
		'operationId',
		'state'
	],
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLFolderMarker class >> complete: aKey operation: anOperationId [
	"The marker of a folder that the action of aKey made whole."

	^ self
		key: aKey
		operation: anOperationId
		state: 'complete'
]

{ #category : 'instance creation' }
GtLFolderMarker class >> deleting: aKey operation: anOperationId [
	"The marker of a folder whose delete started: written before the first entry is deleted and deleted last, so a delete that stopped half way leaves a folder that says so."

	^ self
		key: aKey
		operation: anOperationId
		state: 'deleting'
]

{ #category : 'accessing' }
GtLFolderMarker class >> fileName [
	"The marker file the actions of the marker rule write into the folder they create."

	^ '.folder-marker.json'
]

{ #category : 'instance creation' }
GtLFolderMarker class >> in: aFolder on: aHost [
	"The marker aFolder holds, read from its file through my format, or nil when it holds none or one of a newer format."

	^ (aHost readJson: aFolder / self fileName)
		ifNotNil: [ :aDictionary | 
			| aReading |
			aReading := self jsonFormat read: aDictionary.
			aReading isNewer
				ifTrue: [ nil ]
				ifFalse: [ | aRecord |
					aRecord := aReading dictionary.
					self
						key: (aRecord at: 'key' ifAbsent: [ nil ])
						operation: (aRecord at: 'operation' ifAbsent: [ nil ])
						state: (aRecord at: 'state' ifAbsent: [ nil ]) ] ]
]

{ #category : 'instance creation' }
GtLFolderMarker class >> inProgress: aKey operation: anOperationId [
	"The marker the action of aKey writes before the first file of the folder it creates."

	^ self
		key: aKey
		operation: anOperationId
		state: 'inProgress'
]

{ #category : 'accessing' }
GtLFolderMarker class >> jsonFormat [
	"Rewritten only by the action that made its folder; a marker of a newer format is left out, so its folder counts as unmarked and is never deleted."

	<gtLJsonFormat: #record>
	^ GtLFileFormat named: self fileName version: 1
]

{ #category : 'instance creation' }
GtLFolderMarker class >> key: aKey operation: anOperationId state: aState [
	^ self new
		setKey: aKey
		operation: anOperationId
		state: aState
]

{ #category : 'accessing' }
GtLFolderMarker >> asRecord [
	^ self class jsonFormat
		versioned: (OrderedDictionary new
				at: 'key' put: key;
				at: 'operation' put: operationId;
				at: 'state' put: state;
				yourself)
]

{ #category : 'deleting' }
GtLFolderMarker >> deleteFolder: aFolder on: aHost [
	"Deletes aFolder so that a stop half way never leaves it unmarked: I am written into it first, over the marker it holds, then every other entry is deleted, then I go with the folder. On a volume too full for the temporary file of an atomic write, I am written in place, over the marker or as a new file (GtLHost>>#overwriteJson:in:): about as long as a marker, I may grow it within its block. A folder that cannot be marked (a volume too full for any write, a folder that cannot be written) is not deleted. A link is removed as a link, and nothing is written through it. Answers the deletions made (GtLSafeDeletion), which count what they removed."

	| theDeletions |
	(aHost isFolder: aFolder) ifFalse: [ ^ {aHost deleteTree: aFolder} ].
	[ self writeIn: aFolder on: aHost ]
		on: FileException , FileSystemError
		do: [ [ aHost overwriteJson: self asRecord in: aFolder / self class fileName ]
				on: FileException , FileSystemError
				do: [ :anError | 
					^ self
						error: 'could not mark ' , (aHost fileAt: aFolder) fullName
								, ' as being deleted, so nothing of it was deleted (the volume may be full, or the folder may not be writable): '
								, anError messageText asString ] ].
	theDeletions := OrderedCollection new.
	(aHost childNamesOf: aFolder)
		do: [ :aName | 
			aName = self class fileName
				ifFalse: [ theDeletions add: (aHost deleteTree: aFolder / aName) ] ].
	theDeletions add: (aHost deleteTree: aFolder).
	^ theDeletions asArray
]

{ #category : 'views' }
GtLFolderMarker >> gtMarkerFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Marker';
		priority: 10;
		items: [ {'State' -> (state asString , ': ' , self stateMeaning).
				'Made by' -> (key asString , ', the only action that may delete the folder').
				'Operation' -> operationId asString.
				'File' -> self class fileName} ];
		column: 'Name'
			text: [ :each | each key ]
			width: 100;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLFolderMarker >> isComplete [
	^ state = 'complete'
]

{ #category : 'testing' }
GtLFolderMarker >> isDeleting [
	^ state = 'deleting'
]

{ #category : 'testing' }
GtLFolderMarker >> isOf: anActionKey [
	^ key = anActionKey
]

{ #category : 'accessing' }
GtLFolderMarker >> key [
	"The key of the action that created the folder (GtLAction>>#key)."

	^ key
]

{ #category : 'accessing' }
GtLFolderMarker >> operationId [
	^ operationId
]

{ #category : 'printing' }
GtLFolderMarker >> printOn: aStream [
	aStream
		nextPutAll: 'Folder marker ';
		nextPutAll: state asString;
		nextPutAll: ' by ';
		nextPutAll: operationId asString
]

{ #category : 'initialization' }
GtLFolderMarker >> setKey: aKey operation: anOperationId state: aState [
	key := aKey.
	operationId := anOperationId.
	state := aState
]

{ #category : 'accessing' }
GtLFolderMarker >> state [
	"inProgress, complete once the folder is whole, or deleting once its delete started."

	^ state
]

{ #category : 'accessing' }
GtLFolderMarker >> stateMeaning [
	self isComplete ifTrue: [ ^ 'the folder is whole' ].
	self isDeleting
		ifTrue: [ ^ 'its delete started; the next run or Undo finishes it' ].
	^ 'the folder is being filled; after a crash the next run or Undo deletes it'
]

{ #category : 'writing' }
GtLFolderMarker >> writeIn: aFolder on: aHost [
	aHost writeJson: self asRecord to: aFolder / self class fileName
]
