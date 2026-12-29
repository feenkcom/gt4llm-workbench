"Checks the references refs.py extracted ({{IN}}, tab separated: file, class, selector, kind) in this image; writes the unresolved ones to {{OUT}}: kind, why, class>>selector, file. A reference of kind class (selector -) checks only that the class exists; one of kind sel (class -) only that some class implements the selector. Answers 'checked N unresolved M'. Uses Symbol findInterned: so it makes no symbol."
| lines bad |
bad := OrderedCollection new.
lines := '{{IN}}' asFileReference contents lines reject: [ :each | each isEmpty ].
lines do: [ :each |
	| parts aFile aClassName aSelector aKind isMeta aClass aSymbol |
	parts := each substrings: (String with: Character tab).
	aFile := parts first. aClassName := parts second. aSelector := parts third. aKind := parts fourth.
	aKind = 'sel'
		ifTrue: [
			aSymbol := Symbol findInterned: aSelector.
			(aSymbol notNil and: [ (SystemNavigation default allImplementorsOf: aSymbol) notEmpty ])
				ifFalse: [ bad add: aKind , ' noimpl ' , aSelector , ' | ' , aFile ] ]
		ifFalse: [
			isMeta := aClassName endsWith: ' class'.
			isMeta ifTrue: [ aClassName := aClassName allButLast: 6 ].
			aClass := Smalltalk globals at: (Symbol findInterned: aClassName) ifAbsent: [ nil ].
			(aClass isNil or: [ aClass isBehavior not ])
				ifTrue: [ bad add: aKind , ' noclass ' , parts second , '>>' , aSelector , ' | ' , aFile ]
				ifFalse: [ aKind = 'class' ifFalse: [
					isMeta ifTrue: [ aClass := aClass class ].
					aSymbol := Symbol findInterned: aSelector.
					(aSymbol notNil and: [ (aClass lookupSelector: aSymbol) notNil ])
						ifFalse: [ bad add: aKind , ' nosel ' , parts second , '>>' , aSelector , ' | ' , aFile ] ] ] ] ].
'{{OUT}}' asFileReference ensureDelete; writeStreamDo: [ :s | bad do: [ :b | s nextPutAll: b; lf ] ].
'checked ' , lines size printString , ' unresolved ' , bad size printString
