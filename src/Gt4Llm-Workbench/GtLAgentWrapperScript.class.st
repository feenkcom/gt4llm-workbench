"
I am the shell script that starts an agent, in a terminal or as a detached process, for a work session's run and for the workbench agent.

In order, I:
- change to the agent folder;
- unset the variables of the agent harness that runs this image (such as CLAUDECODE) and those the agent kind removes, unless the environment file sets them again;
- read and delete the agent environment file ({{gtClass:GtLAgentEnvironmentFile}});
- run the lines the run mode adds (such as the launch id, the pid file and the exit on a cancelled marker);
- exec the agent kind's command line, so the process is the agent.

The host's shell ({{gtClass:GtLShellDialect}}) writes my text ({{gtMethod:GtLAgentWrapperScript>>#contents}}), which the Script view shows.
"
Class {
	#name : 'GtLAgentWrapperScript',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'unsetVariables',
		'environmentFile',
		'lines',
		'commandLine',
		'shell'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentWrapperScript class >> folder: aDirectory environmentFile: anEnvironmentFile inheritedEnvironment: aDictionary commandLine: aString [
	^ self new
		setFolder: aDirectory
		environmentFile: anEnvironmentFile
		inheritedEnvironment: aDictionary
		commandLine: aString
]

{ #category : 'building' }
GtLAgentWrapperScript >> addLine: aString [
	lines add: aString
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> commandLine [
	^ commandLine
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> contents [
	^ shell
		wrapperContentsIn: self folder
		unsetting: self unsetVariables
		environmentFile: self environmentFile file
		lines: self lines
		commandLine: self commandLine
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> environmentFile [
	^ environmentFile
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> folder [
	^ folder
]

{ #category : 'gt-extensions' }
GtLAgentWrapperScript >> gtContentsFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Script';
		priority: 10;
		question: 'What does the terminal run to start this agent, in which order?';
		text: [ self contents ]
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> lines [
	"The lines a launch mode adds, run before the agent's command line."

	^ lines
]

{ #category : 'printing' }
GtLAgentWrapperScript >> printOn: aStream [
	aStream
		nextPutAll: 'Agent wrapper in ';
		nextPutAll: folder fullName
]

{ #category : 'initialization' }
GtLAgentWrapperScript >> setFolder: aDirectory environmentFile: anEnvironmentFile inheritedEnvironment: aDictionary commandLine: aString [
	folder := aDirectory.
	environmentFile := anEnvironmentFile.
	unsetVariables := (GtLCommand harnessVariablesIn: aDictionary)
			reject: [ :each | anEnvironmentFile variables includesKey: each ].
	commandLine := aString.
	lines := OrderedCollection new
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> shell: aShellDialect [
	shell := aShellDialect
]

{ #category : 'building' }
GtLAgentWrapperScript >> unsetAlso: theNames [
	"Names the agent kind removes: unset after the login shell's profile ran, unless the environment file sets them again."

	unsetVariables := (unsetVariables
			, (theNames reject: [ :each | environmentFile variables includesKey: each ]))
			asSet asSortedCollection asArray
]

{ #category : 'accessing' }
GtLAgentWrapperScript >> unsetVariables [
	^ unsetVariables
]
