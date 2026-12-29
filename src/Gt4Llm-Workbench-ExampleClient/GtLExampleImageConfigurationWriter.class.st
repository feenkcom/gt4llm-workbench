"
I am the agent configuration writer of an example client that writes its whole Claude folder itself.

I stand for a client that already has code that writes its agent folder: {{gtMethod:GtLExampleImageConfigurationWriter>>#renderInto:context:}} writes CLAUDE.md, one rule file per scope, a hook script, .mcp.json with the image's MCP server at its bound port, .claude/settings.json with a SessionStart hook, a permission and an env key, and .claude/settings.local.json with the effort. A client writes its own the same way, in a subclass of {{gtClass:GtLRenderedFolderConfigurationWriter}}; a spec runs it in a step of its own ({{gtClass:GtLWriteAgentConfigurationAction}}) at every start, after the step of the built-in {{gtClass:GtLWorkbenchConfigurationWriter}}, and what it writes goes through the same plan as every writer's ({{gtClass:GtLScratchFolderContributions}}). The agent image configuration examples of Gt4Llm-Workbench-Examples use me.
"
Class {
	#name : 'GtLExampleImageConfigurationWriter',
	#superclass : 'GtLRenderedFolderConfigurationWriter',
	#instVars : [
		'scopes'
	],
	#category : 'Gt4Llm-Workbench-ExampleClient-Examples',
	#package : 'Gt4Llm-Workbench-ExampleClient',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleImageConfigurationWriter class >> jsonType [
	^ 'example.renderedFolder'
]

{ #category : 'instance creation' }
GtLExampleImageConfigurationWriter class >> scopes: theNames [
	^ self new scopes: theNames
]

{ #category : 'accessing' }
GtLExampleImageConfigurationWriter >> label [
	^ 'Example client configuration'
]

{ #category : 'converting' }
GtLExampleImageConfigurationWriter >> readSpecParameters: aDictionary [
	scopes := (aDictionary at: 'scopes' ifAbsent: [ #() ]) asArray
]

{ #category : 'writing' }
GtLExampleImageConfigurationWriter >> renderInto: aDirectory context: aContext [
	"As the client writes its folder without the workbench: the hook script names its log in the folder it is written into, which becomes the agent folder."

	| aHook |
	self
		write: '# Client instructions' , String lf , 'Work in the packages of the scopes.'
		to: aDirectory / 'CLAUDE.md'.
	self
		write: '# This work session' , String lf , aContext title
		to: aDirectory / '.claude' / 'rules' / 'session.md'.
	self scopes
		do: [ :each | 
			self
				write: '# Scope ' , each
				to: aDirectory / '.claude' / 'rules' / ('scope-' , each , '.md') ].
	aHook := aDirectory / '.claude' / 'hooks' / 'client.sh'.
	self
		write: '#!/bin/sh' , String lf , 'echo started >> '
				, (aDirectory / '.claude' / 'hooks' / 'client.log') fullName
		to: aHook.
	self
		writeJson: {'mcpServers'
					-> {'gt-image'
								-> {'type' -> 'http'.
										'url' -> (aContext mcpUrlOf: 'mcp')} asOrderedDictionary}
							asOrderedDictionary} asOrderedDictionary
		to: aDirectory / '.mcp.json'.
	self
		writeJson: {'hooks'
					-> {'SessionStart'
								-> {{'hooks'
												-> {{'type' -> 'command'.
															'command' -> aHook fullName} asOrderedDictionary}}
											asOrderedDictionary}} asOrderedDictionary.
				'permissions' -> {'allow' -> #('mcp__gt-image__*')} asOrderedDictionary.
				'env' -> {'CLIENT_FLAG' -> '1'} asOrderedDictionary} asOrderedDictionary
		to: aDirectory / '.claude' / 'settings.json'.
	self
		writeJson: {'effortLevel' -> 'high'} asOrderedDictionary
		to: aDirectory / '.claude' / 'settings.local.json'
]

{ #category : 'accessing' }
GtLExampleImageConfigurationWriter >> scopes [
	^ scopes ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLExampleImageConfigurationWriter >> scopes: theNames [
	scopes := theNames asArray
]

{ #category : 'private' }
GtLExampleImageConfigurationWriter >> write: aString to: aFile [
	aFile parent ensureCreateDirectory.
	(GtLAtomicFile on: aFile) write: aString
]

{ #category : 'private' }
GtLExampleImageConfigurationWriter >> writeJson: aDictionary to: aFile [
	aFile parent ensureCreateDirectory.
	GtLCanonicalJson write: aDictionary toFile: aFile
]

{ #category : 'converting' }
GtLExampleImageConfigurationWriter >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'scopes' put: self scopes
]
