"
I show a root folder another workbench version wrote ({{gtMethod:GtLWorkbench>>#rootProblem}}): its settings.json is of a newer format than this workbench reads. That is one problem of the whole workbench, which its tool and the Start card show. Create, every change of a setting and every change of a category are refused there and write nothing ({{gtMethod:GtLWorkbenchRootOfAnotherVersionExamples>>#aNewerSettingsFileRefusesCreateASettingAndACategory}}). Stop and Delete of a row still run ({{gtMethod:GtLWorkbenchRootOfAnotherVersionExamples>>#stopAndDeleteStillRunInARootOfAnotherVersion}}), and a row whose session.json is read-only refuses Rename ({{gtMethod:GtLWorkbenchDescriptorReadExamples>>#renameIsNotOfferedWhereSessionJsonIsReadOnly}}).

A root this workbench writes never gets the problem, whatever happens to it while the image runs ({{gtMethod:GtLWorkbenchRootOfAnotherVersionExamples>>#aFreshRootNeverGetsARootProblem}}). A root without settings.json is not recognised as one another version wrote.
"
Class {
	#name : 'GtLWorkbenchRootOfAnotherVersionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchRootOfAnotherVersionExamples >> aFreshRootNeverGetsARootProblem [
	"A root this workbench writes never gets the problem, whatever happens while the image runs: activated on a missing folder, after a Create and a setting, after the root was emptied by hand and the lease renewed, and for a workbench made on it again, as at a restart. Nothing marks the root, so nothing can go missing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a root folder this workbench version writes never refuses itself: only a settings.json of a newer format makes it a root another workbench version wrote'>
	| aWorkbench aSetting aCreate aRestarted |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSetting := GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ].
	self assert: aWorkbench rootProblem isNil.
	aWorkbench activate.
	aWorkbench monitor stop.
	self assert: aWorkbench lease state equals: #held.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	self assert: (aWorkbench changeSettingAt: aSetting key to: '3') isNil.
	self assert: aWorkbench rootProblem isNil.
	aWorkbench layout root children do: [ :each | each ensureDeleteAll ].
	aWorkbench lease renew.
	self assert: aWorkbench lease state equals: #held.
	self assert: (aWorkbench addCategory: 'Parsers') isNil.
	self assert: (aWorkbench changeSettingAt: aSetting key to: '4') isNil.
	self assert: aWorkbench rootProblem isNil.
	aRestarted := GtLWorkbench
			root: aWorkbench layout root
			system: aWorkbench system.
	self assert: aRestarted settings maxRunningImages equals: 4.
	self assert: aRestarted rootProblem isNil.
	^ aRestarted
]

{ #category : 'examples' }
GtLWorkbenchRootOfAnotherVersionExamples >> aNewerSettingsFileRefusesCreateASettingAndACategory [
	"A settings.json of a newer format means that another workbench version wrote the root. The workbench lists the row it reads and says so once, in its tool and on the Start card. Create, a setting, a new category and the category of a row are refused with that problem, and no file of the root changes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a root folder whose settings.json another workbench version wrote is one problem of the workbench, shown in its tool and on the Start card; Create and every change of a setting or a category are refused there and write nothing: the user chooses a new root folder'>
	| aWorkbench aProblem theFiles aRow aCreate aSetting aTool |
	aWorkbench := self
			workbenchOnARootOfAnotherVersion: GtLWorkbenchExamples new stoppedWorkSession workbench.
	aProblem := 'this root folder was written by another workbench version: choose a new root folder'.
	self assert: aWorkbench rootProblem equals: aProblem.
	aWorkbench catalog scan.
	theFiles := self contentsOfFilesUnder: aWorkbench layout root.
	self assert: aWorkbench workSessions size equals: 1.
	aRow := aWorkbench workSessions first.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isRefused.
	self assert: aCreate reason equals: aProblem.
	self assert: aWorkbench workSessions size equals: 1.
	aSetting := GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ].
	self assert: (aWorkbench change: aSetting to: '3') reason equals: aProblem.
	self assert: (aWorkbench addCategory: 'Parsers') equals: aProblem.
	self assert: (aWorkbench put: aRow intoCategory: 'Parsers') equals: aProblem.
	self assert: aWorkbench createRefusal equals: aProblem.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aTool updateNote.
	self assert: aTool noteText equals: aProblem.
	self
		assert: (GtLStartCardElement new workbench: aWorkbench) noteText
		equals: aProblem.
	self
		assert: (self contentsOfFilesUnder: aWorkbench layout root)
		equals: theFiles.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchRootOfAnotherVersionExamples >> contentsOfFilesUnder: aDirectory [
	^ (((aDirectory allChildren reject: [ :each | each isDirectory ])
		collect: [ :each | (each relativeTo: aDirectory) pathString -> each binaryContents ])
		asSortedCollection: [ :a :b | a key <= b key ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchRootOfAnotherVersionExamples >> stopAndDeleteStillRunInARootOfAnotherVersion [
	"Another workbench version wrote the root while one of its work sessions runs. This workbench activates there, takes the lease and knows the row's processes, so Stop of the agent and of the image, and then Delete, still run: the user stops and cleans up before choosing a new root folder. settings.json stays as it is."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 in a root folder another workbench version wrote, Stop, Kill, Delete and the shutdowns of the quit policy still run on the rows whose processes are known'>
	| aWorkbench theSettings aRow aDelete |
	aWorkbench := self
			workbenchOnARootOfAnotherVersion: GtLWorkbenchExamples new createdWorkSession workbench.
	theSettings := aWorkbench layout settingsFile binaryContents.
	aWorkbench activate.
	aWorkbench monitor stop.
	self assert: aWorkbench lease state equals: #held.
	self assert: aWorkbench rootProblem notNil.
	aRow := aWorkbench workSessions first.
	aWorkbench monitor probeAll.
	self assert: aRow status state equals: GtLWorkSessionState running.
	self assert: aRow stopAgent isDone.
	self assert: aRow stopImage isDone.
	self assert: aRow status state equals: GtLWorkSessionState stopped.
	aDelete := aRow delete.
	aDelete isEndSettled
		ifFalse: [ aDelete waitWithin: aWorkbench settings stopAllTimeout ].
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench layout settingsFile binaryContents equals: theSettings.
	^ aDelete
]

{ #category : 'fixtures' }
GtLWorkbenchRootOfAnotherVersionExamples >> workbenchOnARootOfAnotherVersion: aFirstWorkbench [
	"Another workbench version writes a settings.json of a newer format into the root of aFirstWorkbench; then a workbench of this version is made on that root, as at a start, on the same environment, so that it sees the same processes."

	GtLCanonicalJson
		write: (OrderedDictionary new
				at: GtLWorkbenchSettings jsonFormat versionKey
					put: GtLWorkbenchSettings jsonFormat version + 1;
				at: 'maxRunningImages' put: 2;
				yourself)
		toFile: aFirstWorkbench layout settingsFile.
	^ GtLWorkbenchExamples new
		memoryWorkbenchAt: aFirstWorkbench layout root basename
		environment: aFirstWorkbench system
]
