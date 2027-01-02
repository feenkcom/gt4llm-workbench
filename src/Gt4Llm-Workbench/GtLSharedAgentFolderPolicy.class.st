"
I am the agent folder policy of a shared agent folder that the workbench makes: `<root>/agents-shared/<name>` ({{gtMethod:GtLWorkbenchLayout>>#sharedAgentsDirectory}}), made by the first work session that starts its agent there; my default name is default. A name follows the rule of new folder names ({{gtMethod:GtLExplicitNamingPolicy class>>#problemsOfFolderName:}}), so no two names are one folder on a case-insensitive volume or one project of Claude Code.

Several work sessions start their agent from my folder, each with its own image and MCP servers, so they share what Claude Code keeps per folder: its default memory, the project of the transcripts, the approvals and a CLAUDE.md kept by hand. The folder holds one configuration: a work session whose folder configuration differs is refused ({{gtMethod:GtLWorkSessionRequest>>#agentFolderProblemsFor:}}), while the run choices (model, effort, permission mode, memory, run mode) may differ. Like an existing folder ({{gtClass:GtLExistingAgentFolderPolicy}}), my folder is written once and written again only by Refresh configuration ({{gtMethod:GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart}}), and no Delete deletes a folder under agents-shared, also one chosen by its path ({{gtMethod:GtLWorkSessionDeletion>>#keepsTheSharedFolder}}).
"
Class {
	#name : 'GtLSharedAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#instVars : [
		'name'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy class >> defaultName [
	^ 'default'
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 25>
	^ 'Shared folder'
]

{ #category : 'persistence' }
GtLSharedAgentFolderPolicy class >> jsonType [
	^ 'shared'
]

{ #category : 'instance creation' }
GtLSharedAgentFolderPolicy class >> named: aName [
	^ self new name: aName
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy class >> useFormText: aString in: aRequest [
	aRequest useSharedAgentFolder: aString
]

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy >> existingFolderIn: aLayout [
	"The folder once a work session made it; before, there is nothing in it to check."

	| aDirectory |
	aDirectory := (self folderIn: aLayout) ifNil: [ ^ nil ].
	^ aDirectory isDirectory ifTrue: [ aDirectory ] ifFalse: [ nil ]
]

{ #category : 'resolving' }
GtLSharedAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ self folderIn: aLayout
]

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy >> folderIn: aLayout [
	"My folder, <root>/agents-shared/<name> by its real path; nil for a name the rule of folder names refuses (problemsFor:), so that no path is built from it."

	(GtLExplicitNamingPolicy isFolderName: self name) ifFalse: [ ^ nil ].
	^ aLayout realFileOf: aLayout sharedAgentsDirectory / self name
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy >> formChoice [
	^ #sharedFolder
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy >> formText [
	^ self name
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy >> hasFormText [
	^ true
]

{ #category : 'testing' }
GtLSharedAgentFolderPolicy >> isShared [
	^ true
]

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy >> label [
	^ 'shared folder agents-shared/' , self name
]

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy >> name [
	^ name ifNil: [ self class defaultName ]
]

{ #category : 'accessing' }
GtLSharedAgentFolderPolicy >> name: aString [
	name := aString
]

{ #category : 'validating' }
GtLSharedAgentFolderPolicy >> problemsFor: aRequest [
	^ (GtLExplicitNamingPolicy problemsOfFolderName: self name)
		ifEmpty: [ #() ]
		ifNotEmpty: [ :theProblems | 
			{'no shared agent folder ' , self name printString , ': '
					, ('; ' join: theProblems)} ]
]

{ #category : 'converting' }
GtLSharedAgentFolderPolicy >> readSpecParameters: aDictionary [
	name := aDictionary at: 'name' ifAbsent: [ nil ]
]

{ #category : 'form' }
GtLSharedAgentFolderPolicy >> summaryText [
	^ 'shared folder ' , self name
]

{ #category : 'converting' }
GtLSharedAgentFolderPolicy >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'name' put: self name
]

{ #category : 'configuration' }
GtLSharedAgentFolderPolicy >> writesConfigurationAtEveryStart [
	^ false
]
