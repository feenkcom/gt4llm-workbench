"
I am what one writer of one work session's agent image owns in an agent folder.

I am the record `<work session>/<writer type>` of the agent image's manifest, .gtl-image-configuration.json ({{gtMethod:GtLAgentFolder>>#imageRecordFor:writer:}}), with the sections of {{gtClass:GtLAgentFolderRecord}} and who wrote me last: the writer, its VM session and the time ({{gtMethod:GtLImageAgentFolderRecord>>#noteWrittenBy:vmSession:at:}}). The agent image writes its configuration at every start with its own record ({{gtClass:GtLWriteAgentConfigurationAction}}), so several work sessions and writers can share one folder without writing over each other.

What two agent image records wrote the same is owned by both while it stays the same ({{gtMethod:GtLImageAgentFolderRecord>>#sharingRecords}}), so a work session that leaves the folder ({{gtMethod:GtLAgentFolder>>#releaseImageRecordsOf:}}) leaves it to the other. A record that owns nothing goes, and with no record left the file goes ({{gtMethod:GtLAgentFolder>>#saveImageManifest}}). The workbench image reads every record to show who wrote which file and key.
"
Class {
	#name : 'GtLImageAgentFolderRecord',
	#superclass : 'GtLAgentFolderRecord',
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLImageAgentFolderRecord class >> fileName [
	^ '.gtl-image-configuration.json'
]

{ #category : 'instance creation' }
GtLImageAgentFolderRecord class >> folder: anAgentFolder key: aKey [
	^ self new
		setFolder: anAgentFolder
		name: aKey
		sectionKeys: {'records'.
				aKey}
]

{ #category : 'manifest' }
GtLImageAgentFolderRecord class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat
		named: self fileName
		version: 1
		migrations: #()
]

{ #category : 'manifest' }
GtLImageAgentFolderRecord >> dictionary [
	"My section of the agent image's manifest, made when first asked: the folder reads and saves it."

	^ folder imageManifest sectionAt: sectionKeys
]

{ #category : 'removing' }
GtLImageAgentFolderRecord >> forget [
	folder forgetImageRecord: self
]

{ #category : 'views' }
GtLImageAgentFolderRecord >> gtRecordFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Record';
		priority: 5;
		question: 'Which work session''s agent image wrote this record, with which writer, in which VM session and when, and how much does it own?';
		items: [ {'Work session' -> self workSessionName.
				'Writer type' -> self writerType.
				'Written by' -> (self writer ifNil: [ '' ]).
				'VM session' -> (self vmSessionId ifNil: [ '' ]).
				'Written at' -> (self writtenAt ifNil: [ '' ]).
				'Files' -> (self dictionary at: 'files' ifAbsent: [ #() ]) size printString.
				'Settings keys'
					-> (self settingsKeys inject: 0 into: [ :aSum :each | aSum + each size ])
							printString.
				'Lists'
					-> (self listElements inject: 0 into: [ :aSum :each | aSum + each size ])
							printString} ];
		column: 'Entry'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'manifest' }
GtLImageAgentFolderRecord >> noteWrittenBy: aWriterLabel vmSession: anId at: aDateAndTime [
	self dictionary
		at: 'writer' put: aWriterLabel;
		at: 'vmSessionId' put: anId;
		at: 'writtenAt' put: aDateAndTime printString
]

{ #category : 'manifest' }
GtLImageAgentFolderRecord >> saveManifest [
	folder saveImageManifest
]

{ #category : 'sharing' }
GtLImageAgentFolderRecord >> sharingRecords [
	"Every other agent image record of the folder: a file or key two of us write the same is owned by both, while it stays the same."

	^ folder imageRecords reject: [ :each | each isSameRecordAs: self ]
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> vmSessionId [
	^ self dictionary at: 'vmSessionId' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> workSessionName [
	^ name copyUpToLast: $/
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writer [
	^ self dictionary at: 'writer' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writerName [
	^ 'the agent image'
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writerType [
	^ name copyAfterLast: $/
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writtenAt [
	^ self dictionary at: 'writtenAt' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writtenByText [
	^ 'the agent image (' , self workSessionName , ', ' , self writerType , ')'
]

{ #category : 'accessing' }
GtLImageAgentFolderRecord >> writtenRows [
	^ {(name , ': written by') -> self writer printString.
		(name , ': VM session') -> self vmSessionId printString.
		(name , ': written at') -> self writtenAt printString}
]
