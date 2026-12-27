"
I am one manifest file of an agent folder, read once and saved only over the file I read.

An agent folder has two: the workbench's .gtl-workbench.json ({{gtMethod:GtLAgentFolder>>#workbenchManifest}}) and the agent image's .gtl-image-configuration.json ({{gtMethod:GtLAgentFolder>>#imageManifest}}). I hold the file's dictionary, with one section per record ({{gtMethod:GtLAgentFolderManifest>>#sectionAt:}}); the records change it and the folder saves it.

{{gtMethod:GtLAgentFolderManifest>>#save}} and {{gtMethod:GtLAgentFolderManifest>>#delete}} refuse a file that changed on disk since I read it, by the digest of what I read, so that two writers never lose each other's changes: read it again first ({{gtMethod:GtLAgentFolderManifest>>#forget}}). A file of a newer format that does not say it is compatible is read only ({{gtMethod:GtLAgentFolderManifest>>#readOnlyProblem}}); one of an older format is copied to my backup file before it is written in the current format ({{gtClass:GtLJsonFile}}).
"
Class {
	#name : 'GtLAgentFolderManifest',
	#superclass : 'Object',
	#instVars : [
		'file',
		'format',
		'sections',
		'backupFile',
		'dictionary',
		'digest',
		'jsonFile'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFolderManifest class >> file: aFile format: aFileFormat sections: theKeys [
	^ self new
		setFile: aFile
		format: aFileFormat
		sections: theKeys
]

{ #category : 'accessing' }
GtLAgentFolderManifest >> backupFile: aFile [
	backupFile := aFile
]

{ #category : 'writing' }
GtLAgentFolderManifest >> delete [
	"Like save, never when another writer saved the file since I read it, nor a file of a newer format."

	self readOnlyProblem
		ifNotNil: [ :aProblem | ^ self error: file basename , ' is not deleted: ' , aProblem ].
	self ensureUnchangedOnDisk.
	file ensureDelete.
	self forget
]

{ #category : 'reading' }
GtLAgentFolderManifest >> dictionary [
	"Read once from disk, or made when there is none yet; the digest of what was read guards the next save."

	^ dictionary
		ifNil: [ dictionary := self jsonFile exists
					ifTrue: [ self jsonFile read dictionary ]
					ifFalse: [ self emptyDictionary ].
			digest := self digestOnDisk.
			dictionary ]
]

{ #category : 'reading' }
GtLAgentFolderManifest >> digestOnDisk [
	^ file exists
		ifTrue: [ GtLAtomicFile digestOf: file contents ]
		ifFalse: [ nil ]
]

{ #category : 'private' }
GtLAgentFolderManifest >> emptyDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new.
	aDictionary at: 'formatVersion' put: format version.
	sections do: [ :each | aDictionary at: each put: OrderedDictionary new ].
	^ aDictionary
]

{ #category : 'private' }
GtLAgentFolderManifest >> ensureUnchangedOnDisk [
	self dictionary.
	self digestOnDisk = digest
		ifFalse: [ self
				error: 'the manifest ' , file fullName
						, ' changed on disk since it was read: read it again before writing' ]
]

{ #category : 'testing' }
GtLAgentFolderManifest >> exists [
	^ file exists
]

{ #category : 'accessing' }
GtLAgentFolderManifest >> file [
	^ file
]

{ #category : 'reading' }
GtLAgentFolderManifest >> forget [
	"The next question reads the file again: another writer may have saved it since."

	dictionary := nil.
	digest := nil.
	jsonFile := nil
]

{ #category : 'testing' }
GtLAgentFolderManifest >> isRead [
	^ dictionary notNil
]

{ #category : 'reading' }
GtLAgentFolderManifest >> jsonFile [
	^ jsonFile ifNil: [ jsonFile := GtLJsonFile on: file format: format ]
]

{ #category : 'printing' }
GtLAgentFolderManifest >> printOn: aStream [
	aStream
		nextPutAll: 'Manifest ';
		nextPutAll: file fullName
]

{ #category : 'reading' }
GtLAgentFolderManifest >> readOnlyProblem [
	"Why nothing may act on my file, or nil: it is of a newer format that does not say this one is compatible (GtLFormatReading>>isReadOnly), so what its records say is another writer's."

	self exists ifFalse: [ ^ nil ].
	self dictionary.
	^ self jsonFile readProblem
]

{ #category : 'writing' }
GtLAgentFolderManifest >> save [
	"Never over a file another writer saved since I read it, nor over one of a newer format (GtLJsonFile); one of an older format is copied to the backup file first."

	self ensureUnchangedOnDisk.
	backupFile ifNotNil: [ :aFile | self jsonFile backupFile: aFile ].
	self jsonFile write: dictionary.
	dictionary := self jsonFile reading dictionary.
	digest := self digestOnDisk
]

{ #category : 'reading' }
GtLAgentFolderManifest >> sectionAt: theKeys [
	"The dictionary at the key path, made when absent: the section of one record."

	^ theKeys
		inject: self dictionary
		into: [ :aDictionary :aKey | aDictionary at: aKey ifAbsentPut: [ OrderedDictionary new ] ]
]

{ #category : 'initialization' }
GtLAgentFolderManifest >> setFile: aFile format: aFileFormat sections: theKeys [
	file := aFile.
	format := aFileFormat.
	sections := theKeys asArray
]
