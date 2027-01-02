"
I am one command line as a value: the program, its arguments, a working directory, variables to set and to remove, and a log file.

I am made with {{gtMethod:GtLCommand class>>#executable:arguments:}} and run by a host's processes service ({{gtClass:GtLProcessService}}). A host's shell renders me ({{gtMethod:GtLShellDialect>>#commandLineOf:}}, {{gtMethod:GtLShellDialect>>#detachedLineOf:}}), and I print myself as the line of the POSIX shell ({{gtMethod:GtLCommand>>#commandString}}) for traces, views and errors.

Unless I am told which variables to remove, I remove those of the agent harness that runs this image ({{gtMethod:GtLCommand class>>#harnessVariables}}: what Claude Code sets for the processes it starts, {{gtMethod:GtLCommand class>>#harnessVariableNames}} and the CLAUDE_CODE_ and CLAUDE_AGENT_SDK variables, and the session's choices of {{gtMethod:GtLCommand class>>#harnessSessionVariableNames}} only when this image runs under a Claude Code session, which {{gtMethod:GtLCommand class>>#harnessMarkerNames}} tell), so a process started from an image that an agent drives does not take them over.
"
Class {
	#name : 'GtLCommand',
	#superclass : 'Object',
	#instVars : [
		'executable',
		'arguments',
		'workingDirectory',
		'environment',
		'removedVariables',
		'logFile'
	],
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'instance creation' }
GtLCommand class >> executable: aString arguments: aCollection [
	^ self new
		executable: aString;
		arguments: aCollection;
		yourself
]

{ #category : 'agent harness' }
GtLCommand class >> harnessMarkerNames [
	"The variables whose presence says that this image runs under a Claude Code session: those Claude Code sets for the processes it starts and that name Claude Code itself, also when the Claude Agent SDK runs it (CLAUDE_AGENT_SDK_VERSION). AI_AGENT is not one of them: it says only that some agent runs the process."

	^ #('CLAUDECODE' 'CLAUDE_CODE_ENTRYPOINT' 'CLAUDE_AGENT_SDK_VERSION' 'CLAUDE_PID' 'CLAUDE_CODE_SESSION_ID' 'CLAUDE_CODE_CHILD_SESSION')
]

{ #category : 'agent harness' }
GtLCommand class >> harnessSessionVariableNames [
	"The choices a Claude Code session passes to the processes it starts (its effort, its prompt caching): removed only under such a session (harnessMarkerNames), since a person may export them to configure Claude Code."

	^ #('CLAUDE_EFFORT' 'ENABLE_PROMPT_CACHING_1H')
]

{ #category : 'agent harness' }
GtLCommand class >> harnessVariableNames [
	"The variables Claude Code sets for the processes it starts that are always removed: they mark a process as run by an agent (CLAUDECODE, AI_AGENT, CLAUDE_CODE_ENTRYPOINT, CLAUDE_AGENT_SDK_VERSION) and name the running Claude Code and its session (CLAUDE_PID, whose processes a kill guard protects, CLAUDE_CODE_SESSION_ID, CLAUDE_CODE_CHILD_SESSION)."

	^ #('CLAUDECODE' 'AI_AGENT' 'CLAUDE_CODE_ENTRYPOINT' 'CLAUDE_AGENT_SDK_VERSION' 'CLAUDE_PID' 'CLAUDE_CODE_SESSION_ID' 'CLAUDE_CODE_CHILD_SESSION')
]

{ #category : 'agent harness' }
GtLCommand class >> harnessVariablePrefixes [
	^ #('CLAUDE_CODE_' 'CLAUDE_AGENT_SDK')
]

{ #category : 'accessing' }
GtLCommand class >> harnessVariables [
	^ self harnessVariablesIn: Smalltalk os environment asDictionary
]

{ #category : 'environment' }
GtLCommand class >> harnessVariablesIn: anEnvironmentDictionary [
	"Variables of the agent harness that runs this image: a launched agent must not inherit them. They are what Claude Code sets for the processes it starts: each name of harnessVariableNames, removed also where anEnvironmentDictionary lacks it, since a Terminal's shell has its own environment; each name of anEnvironmentDictionary with one of harnessVariablePrefixes; and, only when anEnvironmentDictionary says that this image runs under a Claude Code session (harnessMarkerNames), its choices for the session (harnessSessionVariableNames), which a person may otherwise export to configure Claude Code. A variable a person sets to configure Claude Code, such as CLAUDE_CONFIG_DIR, is not among them."

	| theNames |
	theNames := Set withAll: self harnessVariableNames.
	(self harnessMarkerNames
		anySatisfy: [ :each | anEnvironmentDictionary includesKey: each ])
		ifTrue: [ theNames addAll: self harnessSessionVariableNames ].
	anEnvironmentDictionary
		keysDo: [ :each | 
			(self harnessVariablePrefixes
				anySatisfy: [ :aPrefix | each beginsWith: aPrefix ])
				ifTrue: [ theNames add: each ] ].
	^ theNames asSortedCollection asArray
]

{ #category : 'accessing' }
GtLCommand class >> shell [
	"The shell the host's processes service runs every command through (/bin/sh), so the dialect that quotes my command string."

	^ GtLPosixShell new
]

{ #category : 'accessing' }
GtLCommand class >> shellQuoted: aString [
	"POSIX quoting, for the commands of the POSIX processes service (GtLPosixProcesses); what an agent's launch writes is quoted by its host's shell (GtLShellDialect>>quoted:)."

	^ self shell quoted: aString
]

{ #category : 'accessing' }
GtLCommand >> arguments [
	^ arguments ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLCommand >> arguments: aCollection [
	arguments := aCollection asArray
]

{ #category : 'printing' }
GtLCommand >> commandString [
	"The line the POSIX shell runs me as, for traces, views and errors; a host renders me with its own shell (GtLShellDialect>>commandLineOf:)."

	^ self class shell commandLineOf: self
]

{ #category : 'accessing' }
GtLCommand >> environment [
	^ environment ifNil: [ environment := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLCommand >> environment: aDictionary [
	environment := aDictionary
]

{ #category : 'accessing' }
GtLCommand >> executable [
	^ executable
]

{ #category : 'accessing' }
GtLCommand >> executable: aString [
	executable := aString
]

{ #category : 'views' }
GtLCommand >> gtCommandFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Command';
		priority: 5;
		question: 'Which program does this command run, with which arguments, in which folder and environment, and where does its output go?';
		items: [ {'Program' -> executable.
				'Arguments' -> arguments.
				'Folder' -> workingDirectory.
				'Environment' -> environment.
				'Removed variables' -> removedVariables.
				'Log file' -> logFile.
				'Command line' -> self commandString} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | self viewTextOf: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLCommand >> logFile [
	^ logFile
]

{ #category : 'accessing' }
GtLCommand >> logFile: aFile [
	logFile := aFile
]

{ #category : 'printing' }
GtLCommand >> printOn: aStream [
	aStream nextPutAll: self commandString
]

{ #category : 'accessing' }
GtLCommand >> removedVariables [
	^ removedVariables ifNil: [ self class harnessVariables ]
]

{ #category : 'accessing' }
GtLCommand >> removedVariables: aCollection [
	removedVariables := aCollection
]

{ #category : 'views' }
GtLCommand >> viewTextOf: anObject [
	"A value of my Command view as a person reads it: a list by its words, a dictionary as name=value pairs."

	anObject ifNil: [ ^ '' ].
	anObject isString ifTrue: [ ^ anObject ].
	anObject isDictionary
		ifTrue: [ ^ ' '
				join: (anObject associations
						collect: [ :each | each key asString , '=' , each value asString ]) ].
	anObject isCollection
		ifTrue: [ ^ ' ' join: (anObject collect: [ :each | each asString ]) ].
	^ anObject printString
]

{ #category : 'accessing' }
GtLCommand >> workingDirectory [
	^ workingDirectory
]

{ #category : 'accessing' }
GtLCommand >> workingDirectory: aDirectory [
	workingDirectory := aDirectory
]
