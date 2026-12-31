"
I am a Lepiter page written as a skill into an agent folder: a text the agent loads only when the skill's description fits the request.

A skill lets a page teach a task without filling the agent's context otherwise. I write `<name>/SKILL.md` into the skills folder the agent kind reads (.claude/skills for Claude Code, .agents/skills for Codex): a frontmatter with the name and the description the agent lists the skill by, then the page's text as {{gtMethod:GtLInstructionsPage>>#text}} gives it, one Markdown document however the page nests its sections ({{gtMethod:GtLLepiterSkillPart>>#skillFileText}}, my SKILL.md view). Each page the text links to as [[Page title]] is a file next to it, so the agent reads them without an MCP server.

How to use me:
- {{gtMethod:GtLLepiterSkillPart class>>#pageTitled:description:}} gives a part; the skill's name is made from the page title unless one is given (skillName:), and the name and the description follow the rules of the Agent Skills specification ({{gtMethod:GtLLepiterSkillPart>>#problems}}).
- {{gtMethod:GtLLepiterSkillPart>>#resolvedIn:}} reads the page and the pages it links to. The spec keeps their text, so an agent image writes the skill without the workbench's Lepiter database. A missing page writes nothing and is a note of the New session form, not a problem.
- My files are the workbench's: Refresh configuration writes the page's new text into a file the user did not change, and keeps one the user edited.

Any profile can have me. The workbench agent gets one of me per title of the setting workbenchAgentSkillPages ({{gtMethod:GtLWorkbenchAgent>>#skillParts}}).
"
Class {
	#name : 'GtLLepiterSkillPart',
	#superclass : 'GtLAgentConfigurationPart',
	#instVars : [
		'pageTitle',
		'skillName',
		'description',
		'text',
		'linkedPages'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'naming' }
GtLLepiterSkillPart class >> isNameCharacter: aCharacter [
	^ aCharacter asInteger < 128
		and: [ aCharacter isDigit or: [ aCharacter isLetter and: [ aCharacter isLowercase ] ] ]
]

{ #category : 'naming' }
GtLLepiterSkillPart class >> isValidName: aString [
	^ aString notEmpty
		and: [ aString size <= 64
				and: [ (aString allSatisfy: [ :each | each = $- or: [ self isNameCharacter: each ] ])
						and: [ (aString beginsWith: '-') not
								and: [ (aString endsWith: '-') not and: [ (aString includesSubstring: '--') not ] ] ] ] ]
]

{ #category : 'persistence' }
GtLLepiterSkillPart class >> jsonType [
	^ 'lepiterSkill'
]

{ #category : 'constants' }
GtLLepiterSkillPart class >> maxDescriptionSize [
	"The Agent Skills specification allows at most 1024 characters; Claude Code cuts the listing at 1536."

	^ 1024
]

{ #category : 'naming' }
GtLLepiterSkillPart class >> nameFromTitle: aString [
	"A skill name in the form of the Agent Skills specification: lowercase ASCII letters and digits, words joined by single hyphens, at most 64 characters."

	| aName |
	aName := String
			streamContents: [ :aStream | 
				| isInWord |
				isInWord := false.
				aString asLowercase
					do: [ :aCharacter | 
						(self isNameCharacter: aCharacter)
							ifTrue: [ (isInWord not and: [ aStream position > 0 ]) ifTrue: [ aStream nextPut: $- ].
								aStream nextPut: aCharacter.
								isInWord := true ]
							ifFalse: [ isInWord := false ] ] ].
	aName := aName first: (aName size min: 64).
	[ aName endsWith: '-' ] whileTrue: [ aName := aName allButLast ].
	^ aName
]

{ #category : 'instance creation' }
GtLLepiterSkillPart class >> pageTitled: aTitle [
	^ self new pageTitle: aTitle
]

{ #category : 'instance creation' }
GtLLepiterSkillPart class >> pageTitled: aTitle description: aString [
	^ self new
		pageTitle: aTitle;
		description: aString;
		yourself
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> description [
	^ description
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> description: aString [
	description := self nonBlank: aString
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> folderPath [
	"The skill's folder in an agent folder written without a kind: Claude Code's."

	^ self folderPathFor: nil
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> folderPathFor: anAgentKindOrNil [
	"The skill's folder, relative to the agent folder, as the agent kind reads skills; nil when it reads none."

	^ (self kindWritingInto: anAgentKindOrNil) skillsFolder
		ifNotNil: [ :aFolder | aFolder , '/' , self skillName ]
]

{ #category : 'views' }
GtLLepiterSkillPart >> gtSkillFileFor: aView [
	<gtView>
	^ aView textEditor
		title: 'SKILL.md';
		priority: 5;
		question: 'What does the agent read when it loads this skill, and under which name and description is it listed?';
		text: [ text
				ifNil: [ 'No SKILL.md: the part has no text of the page ' , pageTitle printString
						, ' (it is read when a spec is built or the agent folder is refreshed; a page that is not found writes nothing)' ]
				ifNotNil: [ self skillFileText ] ]
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> label [
	^ 'Skill ' , self skillName , ' (page ' , (pageTitle ifNil: [ 'none' ]) , ')'
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> linkedFileNameOf: aTitle [
	"Never SKILL.md, also on a file system that ignores case."

	| aName |
	aName := self class nameFromTitle: aTitle.
	aName ifEmpty: [ aName := 'page' ].
	aName = 'skill' ifTrue: [ aName := 'skill-page' ].
	^ aName , '.md'
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> linkedPageTitles [
	^ (GtLInstructionsPart text: text) linkedPageTitles
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> linkedPages [
	"Title -> text of the pages the page links to and the database had when the part was resolved."

	^ linkedPages ifNil: [ OrderedDictionary new ]
]

{ #category : 'private' }
GtLLepiterSkillPart >> nonBlank: aString [
	^ (aString isNil or: [ aString isAllSeparators ])
		ifTrue: [ nil ]
		ifFalse: [ aString trimBoth ]
]

{ #category : 'validating' }
GtLLepiterSkillPart >> notesFor: aRequest [
	^ (self notesIn: aRequest workbench lepiterDatabase)
		, ((aRequest agentKind notNil
				and: [ (self folderPathFor: aRequest agentKind) isNil ])
				ifTrue: [ {aRequest agentKind label , ' reads no skills: ' , self label
							, ' is not written into its agent folder'} ]
				ifFalse: [ #() ])
]

{ #category : 'validating' }
GtLLepiterSkillPart >> notesIn: aDatabase [
	"A missing page is not a problem: nothing is written until the page exists, and Refresh writes it then."

	^ (pageTitle notNil
		and: [ (GtLInstructionsPage title: pageTitle database: aDatabase) exists not ])
		ifTrue: [ {'the Lepiter page ' , pageTitle printString
					, ' is not in the Lepiter database: the skill ' , self skillName
					, ' is not written' , self registrationHint} ]
		ifFalse: [ #() ]
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> pageTitle [
	^ pageTitle
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> pageTitle: aString [
	pageTitle := self nonBlank: aString
]

{ #category : 'validating' }
GtLLepiterSkillPart >> problems [
	pageTitle ifNil: [ ^ {'a Lepiter skill part needs the title of its page'} ].
	(self class isValidName: self skillName)
		ifFalse: [ ^ {'the skill name ' , self skillName printString
					, ' is not a skill name (1 to 64 lowercase letters, digits and single hyphens, not at either end): give the part a skillName'} ].
	^ (description notNil and: [ description size > self class maxDescriptionSize ])
		ifTrue: [ {'the description of the skill ' , self skillName , ' has '
					, description size printString
					, ' characters; a skill''s description has at most '
					, self class maxDescriptionSize printString} ]
		ifFalse: [ #() ]
]

{ #category : 'validating' }
GtLLepiterSkillPart >> problemsFor: aContext [
	^ self problems
]

{ #category : 'persistence' }
GtLLepiterSkillPart >> readSpecParameters: aDictionary [
	pageTitle := self string: 'page' in: aDictionary.
	skillName := self string: 'name' in: aDictionary.
	description := self string: 'description' in: aDictionary.
	text := self string: 'text' in: aDictionary.
	linkedPages := (aDictionary at: 'linkedPages' ifAbsent: [ nil ])
			ifNotNil: [ :aLinked | 
				aLinked keys
					inject: OrderedDictionary new
					into: [ :aResult :aTitle | 
						aResult
							at: aTitle put: (self string: aTitle in: aLinked);
							yourself ] ]
]

{ #category : 'validating' }
GtLLepiterSkillPart >> registrationHint [
	^ (pageTitle beginsWith: GtLWorkbenchLepiterRegistration databaseName , ':')
		ifTrue: [ '; the workbench''s pages come with its repository: GtLWorkbenchLepiterRegistration current register adds them' ]
		ifFalse: [ '' ]
]

{ #category : 'resolving' }
GtLLepiterSkillPart >> resolvedIn: aDatabase [
	"A copy with the text of my page and of the pages it links to that aDatabase has; without the page, a copy without text, which writes nothing."

	| aCopy aPage |
	aCopy := self class new
			pageTitle: pageTitle;
			skillName: skillName;
			description: description;
			yourself.
	pageTitle ifNil: [ ^ aCopy ].
	aPage := GtLInstructionsPage title: pageTitle database: aDatabase.
	aPage exists ifFalse: [ ^ aCopy ].
	^ aCopy
		setText: aPage text
		linkedPages: (aPage linkedPageTitles
				inject: OrderedDictionary new
				into: [ :aDictionary :aTitle | 
					(GtLInstructionsPage title: aTitle database: aDatabase)
						in: [ :aLinked | aLinked exists ifTrue: [ aDictionary at: aTitle put: aLinked text ] ].
					aDictionary ])
]

{ #category : 'initialization' }
GtLLepiterSkillPart >> setText: aString linkedPages: aDictionary [
	text := aString.
	linkedPages := aDictionary
]

{ #category : 'rendering' }
GtLLepiterSkillPart >> skillFileText [
	"The SKILL.md: the frontmatter Claude Code lists the skill by, the page's text, then the pages it links to as files of the skill's folder, which the agent reads without an MCP server."

	^ (String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '---';
				lf;
				nextPutAll: 'name: ';
				nextPutAll: self skillName;
				lf.
			description
				ifNotNil: [ :aString | 
					aStream
						nextPutAll: 'description: ';
						nextPutAll: (self yamlQuoted: aString);
						lf ].
			aStream
				nextPutAll: '---';
				lf;
				lf;
				nextPutAll: (text ifNil: [ '' ]) trimRight;
				lf.
			self writeLinkedPagesOn: aStream ]) withUnixLineEndings
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> skillName [
	"The name the part was given, or else one made from the page title."

	^ skillName
		ifNil: [ pageTitle
				ifNil: [ '' ]
				ifNotNil: [ :aTitle | self class nameFromTitle: aTitle ] ]
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> skillName: aString [
	skillName := self nonBlank: aString
]

{ #category : 'accessing' }
GtLLepiterSkillPart >> text [
	"The page's text once resolved (resolvedIn:), nil while the part is not resolved or its page was not found."

	^ text
]

{ #category : 'rendering' }
GtLLepiterSkillPart >> writeLinkedPagesOn: aStream [
	self linkedPageTitles
		ifEmpty: [ ^ self ]
		ifNotEmpty: [ :theTitles | 
			aStream
				lf;
				nextPutAll: '# Lepiter pages';
				lf;
				lf;
				nextPutAll: 'The skill names Lepiter pages as [[Page title]]. Their text is in the files of this skill''s folder:';
				lf;
				lf.
			theTitles
				do: [ :aTitle | 
					aStream nextPutAll: '- '.
					(self linkedPages includesKey: aTitle)
						ifTrue: [ aStream
								nextPut: $[;
								nextPutAll: aTitle;
								nextPutAll: '](';
								nextPutAll: (self linkedFileNameOf: aTitle);
								nextPut: $) ]
						ifFalse: [ aStream
								nextPutAll: aTitle;
								nextPutAll: ': not in the Lepiter database when the skill was written' ].
					aStream lf ] ]
]

{ #category : 'persistence' }
GtLLepiterSkillPart >> writeSpecParametersTo: aDictionary [
	"The resolved text goes too: an agent image writes the skill from session.json, without the workbench image's Lepiter database."

	aDictionary at: 'page' put: pageTitle.
	skillName ifNotNil: [ :aName | aDictionary at: 'name' put: aName ].
	description ifNotNil: [ :aString | aDictionary at: 'description' put: aString ].
	text
		ifNotNil: [ :aText | 
			aDictionary
				at: 'text' put: aText;
				at: 'linkedPages' put: self linkedPages ]
]

{ #category : 'writing' }
GtLLepiterSkillPart >> writeTo: anAgentFolder for: anAgentKind [
	"Answers the skill's folder, or nil when nothing was written: no page text, a problem, an agent kind without skills, or only files the workbench does not own."

	| aFolderPath theWritten |
	(text isNil or: [ self problems notEmpty ]) ifTrue: [ ^ nil ].
	aFolderPath := (self folderPathFor: anAgentKind) ifNil: [ ^ nil ].
	theWritten := OrderedCollection new.
	theWritten
		add: (anAgentFolder
				writeOwnedFile: aFolderPath , '/SKILL.md'
				contents: self skillFileText).
	self linkedPages
		keysAndValuesDo: [ :aTitle :aText | 
			theWritten
				add: (anAgentFolder
						writeOwnedFile: aFolderPath , '/' , (self linkedFileNameOf: aTitle)
						contents: aText withUnixLineEndings) ].
	^ (theWritten allSatisfy: [ :each | each isNil ])
		ifTrue: [ nil ]
		ifFalse: [ anAgentFolder directory resolveString: aFolderPath ]
]

{ #category : 'private' }
GtLLepiterSkillPart >> yamlQuoted: aString [
	"A double-quoted YAML scalar on one line: a description may hold colons, quotes or line ends."

	^ String
		streamContents: [ :aStream | 
			aStream nextPut: $".
			(' ' join: aString lines)
				do: [ :aCharacter | 
					('"\' includes: aCharacter) ifTrue: [ aStream nextPut: $\ ].
					aStream nextPut: aCharacter ].
			aStream nextPut: $" ]
]
