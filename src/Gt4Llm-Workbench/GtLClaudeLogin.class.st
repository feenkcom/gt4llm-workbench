"
I am a login of Claude Code into the Claude folder the agent of a spec runs with (GtLWorkSessionRequest>>#claudeLogin): a script under the workbench's root that runs the claude of the spec's agent kind with that folder (CLAUDE_CONFIG_DIR only for a folder other than Claude's default) and the agent's HOME, in a terminal of the workbench's terminal application, where the user types /login once. The folder is shared by the work sessions that use it. The New session form offers me for None, the setup that writes no Claude settings, on any folder, and the workbench's actions menu for the manager agent on the same terms (GtLManagerAgent>>#claudeLogin); Bedrock has no login.
"
Class {
	#name : 'GtLClaudeLogin',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'spec'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeLogin class >> workbench: aWorkbench spec: aSpec [
	"The login into the Claude folder the agent of aSpec runs with, with the agent kind aSpec has."

	^ self new setWorkbench: aWorkbench spec: aSpec
]

{ #category : 'accessing' }
GtLClaudeLogin >> agentKind [
	^ spec agentKind
]

{ #category : 'accessing' }
GtLClaudeLogin >> directory [
	"The terminal application keeps its log under my directory's logs."

	^ workbench layout root / 'claude-logins'
]

{ #category : 'accessing' }
GtLClaudeLogin >> folderName [
	"The folder the work session's Claude Code runs with (GtLClaudeCodeAgentKind>>#configDirectoryFor:in:)."

	^ (self agentKind configDirectoryFor: spec in: workbench) fullName
]

{ #category : 'views' }
GtLClaudeLogin >> gtScriptFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Script';
		priority: 10;
		question: 'What does the login terminal run, with which Claude folder and variables?';
		text: [ self scriptText ]
]

{ #category : 'actions' }
GtLClaudeLogin >> open [
	"No check of the login state: the user sees it in the terminal."

	self directory ensureCreateDirectory.
	(GtLAtomicFile on: self scriptFile) write: self scriptText.
	workbench environment processRunner
		spawnDetached: (workbench terminalApplication
				commandToOpen: self scriptFile
				titled: 'Claude login: ' , self folderName
				colored: nil
				in: self).
	^ self
]

{ #category : 'printing' }
GtLClaudeLogin >> printOn: aStream [
	aStream
		nextPutAll: 'Claude login to ';
		nextPutAll: self folderName
]

{ #category : 'accessing' }
GtLClaudeLogin >> scriptFile [
	^ self directory
		/ ('login-' , ((SHA256 hashMessage: self folderName) hex first: 12) , '.sh')
]

{ #category : 'accessing' }
GtLClaudeLogin >> scriptText [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '#!/bin/sh';
				lf;
				nextPutAll: 'echo ';
				nextPutAll: (GtLCommand
						shellQuoted: 'Type /login to log Claude Code in to ' , self folderName);
				lf;
				nextPutAll: 'exec ';
				nextPutAll: (self agentKind setup
						shellPrefixWith: self agentKind environmentEntries , self sessionEntries);
				nextPutAll: (GtLCommand shellQuoted: self agentKind executable);
				lf ]
]

{ #category : 'accessing' }
GtLClaudeLogin >> sessionEntries [
	"HOME and CLAUDE_CONFIG_DIR as the work session's agent gets them, so the login lands in its folder whatever the terminal's own HOME or shell profile say; the setup's own folder it sets itself."

	| anEnvironment |
	anEnvironment := workbench resolvedAgentEnvironmentFor: spec.
	^ ((self agentKind setup configDirectory
		ifNil: [ #('HOME' 'CLAUDE_CONFIG_DIR') ]
		ifNotNil: [ #('HOME') ]) select: [ :each | anEnvironment includesKey: each ])
		collect: [ :each | each -> (anEnvironment at: each) ]
]

{ #category : 'initialization' }
GtLClaudeLogin >> setWorkbench: aWorkbench spec: aSpec [
	workbench := aWorkbench.
	spec := aSpec
]
