"
I am what coding agents expect of a host: how Claude Code and Codex name a folder in their own files.

{{gtMethod:GtLAgentConventions>>#claudeTrustKeyFor:}} and {{gtMethod:GtLAgentConventions>>#codexTrustKeyFor:}} are the keys of a folder in Claude Code's and Codex's trust files, the folder's native path. {{gtMethod:GtLAgentConventions>>#claudeSlugOfPath:}} is the name of the folder in which Claude Code keeps a project's sessions: every character but an ASCII letter or digit becomes a hyphen. The rule is written here in plain Pharo so that this package needs no package that reads agent sessions.
"
Class {
	#name : 'GtLAgentConventions',
	#superclass : 'GtLHostService',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'claude' }
GtLAgentConventions >> claudeSlugOfPath: aString [
	"Every character but an ASCII letter or digit becomes -, as Claude Code named the project of a folder with a space, +, é and parentheses (claude 2.1.345)."

	^ aString
		collect: [ :each | 
			(each isAlphaNumeric and: [ each asInteger < 128 ])
				ifTrue: [ each ]
				ifFalse: [ $- ] ]
]

{ #category : 'claude' }
GtLAgentConventions >> claudeTrustKeyFor: aFolder [
	"The key of a folder's project entry in Claude's trust file."

	^ self host nativePathOf: aFolder
]

{ #category : 'codex' }
GtLAgentConventions >> codexTrustKeyFor: aFolder [
	"The key of a folder's project table in Codex's trust file."

	^ self host nativePathOf: aFolder
]
