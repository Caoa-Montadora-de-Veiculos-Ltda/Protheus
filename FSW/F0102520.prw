#INCLUDE "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"
/*/{Protheus.doc} F0102520
			Manutenção de Layouts x Ações [LSMW]
            Controle de Acessos MIT031-[IDs 25B/61B]

            Tabela P41

            Os dados Iniciais devem ser incluidos na criação do Layout na tabela P02
            A Exclusão de um Layoyt deve também realizar a exclusão do Controle de Acessos P40/P41

@author 	Alexandre Caetano
@since 		07/08/2025
@version 	12.1.2410
@type 		User function
/*/
User Function F0102520()
	Local oBrowse as object

	//Criação do objeoto Browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias( "P41" )
	oBrowse:SetDescription( "Manutenção de Layouts x Ações [LSMW]"              )
	oBrowse:SetMenuDef(  "F0102520"                                             )
	oBrowse:SetMainProc( "F0102520"                                             )

	//Ativa o Browse
	oBrowse:Activate()

Return( Nil )
/*/{Protheus.doc} MenuDef
			Manutenção de Layouts x Ações [LSMW] - Menu Funcional
@author 	Alexandre Caetano
@since 		07/08/2025
/*/
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE "Pesquisar"	ACTION "PesqBrw"				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"	ACTION "VIEWDEF.F0102520"		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"		ACTION "VIEWDEF.F0102520"		OPERATION 3 ACCESS 0
    ADD OPTION aRotina TITLE "Alterar"		ACTION "VIEWDEF.F0102520"		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"		ACTION "VIEWDEF.F0102520"		OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Imprimir"		ACTION "VIEWDEF.F0102520"		OPERATION 8 ACCESS 0
	
Return( aRotina )
/*/{Protheus.doc} ModelDef
		Definicao do Modelo
@type  	Static Function
@author Alexandre Caetano
@since 	13/08/2025
@param	Nil
@return aModel, Object, Modelo do MVC
/*/
Static Function ModelDef()
	Local oStruPai   	:= FWFormStruct(1	,"P41"	,{|cCampo| Alltrim(cCampo) $ "P41_LAYP02|P41_DESLAY"}	)
	Local oStruFilho 	:= FWFormStruct(1	,"P41"	)
	Local aRelation  	:= {}
	Local oModel	
	Local bVldLayP02	:= FWBuildFeature( STRUCT_FEATURE_VALID, 	'U_F0102522()'	)
	Local bLinPost		:= {|oGridModel, nLine|LinPostGrid(oGridModel, nLine)}

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("M0102510")

	oModel:AddFields("P41MASTER", /*cOwner*/, oStruPai)
	oModel:AddGrid("P41DETAIL","P41MASTER",oStruFilho,/*bLinePre*/,bLinPost,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,/*bLoad*/ )

	oModel:SetDescription("Manutenção de Layouts x Ações [LSMW]"						)
	oModel:GetModel("P41MASTER"):SetDescription( "Manutenção de Layouts x Ações [LSMW]"	)
	oModel:GetModel("P41DETAIL"):SetDescription( "Permissões por Usuário" 				)

	oModel:SetPrimaryKey({})

	//Fazendo o relacionamento
	aAdd(aRelation, {"P41_FILIAL"  	,"FWxFilial('P41')"} 	)	
	aAdd(aRelation, {"P41_LAYP02" 	,"P41_LAYP02"}			)	

	oModel:SetRelation("P41DETAIL"	,aRelation	,"P41_FILIAL + P41_LAYP02")	//P41_FILIAL + P41_LAYP02 
	oStruPai:SetProperty("P41_LAYP02"	,MODEL_FIELD_VALID		,bVldLayP02	)

Return(oModel)
/*/{Protheus.doc} ViewlDef
		Definicao da Visao
@type  	Static Function
@author Alexandre Caetano
@since 	13/08/2025
@param	Nil
@return aView, Object, Visao do MVC
/*/
Static Function ViewDef()
	Local oModel     := FWLoadModel("F0102520")
	Local oStruPai   := FWFormStruct(2	,"P41"	,{|cCampo| Alltrim(cCampo) 	$ "P41_LAYP02|P41_DESLAY"}								)
	Local oStruFilho := FWFormStruct(2	,"P41"	,{|cCampo| !Alltrim(cCampo) $ "P41_ID|P41_LAYP02|P41_DESLAY|P41_USUALT|P41_STAMP"}	)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P41"	,oStruPai		,"P41MASTER" )
	oView:AddGrid("GRID_P41"	,oStruFilho		,"P41DETAIL" )

	//Partes da tela
	oView:CreateHorizontalBox("CABEC"	,20			)
	oView:CreateHorizontalBox("GRID"	,80			)
	oView:SetOwnerView("VIEW_P41"		,"CABEC"	)
	oView:SetOwnerView("GRID_P41"		,"GRID"		)

	//Titulos
	oView:EnableTitleView("VIEW_P41", "Manutenção de Layouts x Ações [LSMW]"	)
	oView:EnableTitleView("GRID_P41", "Permissões por Usuário"					)	

Return(oView)
/*/{Protheus.doc} F0102521
		Retorna When dos campos de ações do Layout conforme cadastro P40
		Executada a partir do SX3 [X3_WHEN]

@type  	User Function
@author Alexandre Caetano
@since 	13/08/2025
@param	cCampo	,character 		,Campo da P40 (Ex. P40_INCLUI)
@return lRet	,logical		,.T. - Permite edição do campo
								 .F. - Não permite edição do campo
/*/
User Function F0102521(cCampo	as character )
	Local aAreas	as array
	Local cLayP02	as character
	Local lRet		as logical
	Local oP41Modl	as object
	Local oP41Flds	as Object	

	lRet			:= .F.
	aAreas 	        :=  {   P40->( FWGetArea() )	,;
							FWGetArea()   			 ;
						}

	oP41Modl   		:= FWLoadModel("F0102520")
	oP41Modl   		:= FWModelActive()
	oP41Flds 		:= oP41Modl:GetModel( 'P41MASTER' 	)

	cLayP02			:= oP41Flds:GetValue('P41_LAYP02'	)

	if !Empty(cLayP02)

		dbSelectArea("P40")	
		P40->( dbSetOrder(2) )	//P40_FILIAL + P40_LAYP02

		if P40->( msSeek( FWxFilial("P40") + cLayP02 ) 	)

			If P40->(&cCampo)  == "1"
				lRet	:= .T.
			Endif

		Endif

	Else

		cMsgErr	:= 	"Layout informado não localizado!"

		cMsgSol := 	"Informe um Layout existente. " + CRLF +;
					"Utilize a telcla F3 para selecionar o Layout desejado"

		Help(	NIL											,; 
				NIL											,;
				"P41MASTER"				                	,;
				NIL											,; 
				cMsgErr						            	,;
				1											,;	 
				0											,;
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				{cMsgSol}	     ;
			)

	Endif
	
	aEval( aAreas	,{|x| FWRestArea(x)} )
Return(lRet)
/*/{Protheus.doc} F0102522
		Valid Campo P41_LAYP02

@type  	User Function
@author Alexandre Caetano
@since 	13/08/2025
@param	
@return lRet	,logical		,.T. - OK
								 .F. - Falha
/*/
User Function F0102522()
	Local aAreas	as array
	Local cLayP02	as character
	Local cMsgErr	as character
	Local cMsgSol	as character
	Local lRet		as logical

	lRet			:= .T.
	aAreas 	        :=  {   P40->( FWGetArea() )	,;
							P41->( FWGetArea() )	,;
							FWGetArea()   			 ;
						}

	cLayP02			:= FwFldGet("P41_LAYP02")

	dbSelectArea("P40")	
	P40->( dbSetOrder(2) )	//P40_FILIAL + P40_LAYP02

	if !P40->( msSeek( FWxFilial("P40") + cLayP02 ) )	

		cMsgErr	:= 	"Layout informado não localizado!"

		cMsgSol := 	"Informe um Layout existente. " + CRLF +;
					"Utilize a telcla F3 para selecionar o Layout desejado"

		Help(	NIL											,; 
				NIL											,;
				"P41MASTER"				                	,;
				NIL											,; 
				cMsgErr						            	,;
				1											,;	 
				0											,;
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				{cMsgSol}	     ;
			)

		lRet	:= .F.
	Else

		if P40->P40_ATIVO == "1"	

			if INCLUI

				dbSelectArea("P41")	
				P41->( dbSetOrder(1) )	//P40_FILIAL + P40_LAYP02

				if P41->( msSeek( FWxFilial("P40") + cLayP02 ) )

					cMsgErr	:= 	"Layout informado já possui permissões concedidas"

					cMsgSol := 	"Para inclusão de usuários x permissões para este Layout utilize a opção ALTERAR"

					Help(	NIL											,; 
							NIL											,;
							"P41MASTER"				                	,;
							NIL											,; 
							cMsgErr						            	,;
							1											,;	 
							0											,;
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							{cMsgSol}	     ;
						)

					lRet	:= .F.	

				Endif

			Endif

		Else

			cMsgErr	:= 	"Layout informado não esta Ativo"

			cMsgSol := 	"Selecione um Layout Ativo " + CRLF							+;
						"Utilize a telcla F3 para selecionar o Layout desejado"						

			Help(	NIL											,; 
					NIL											,;
					"P41MASTER"				                	,;
					NIL											,; 
					cMsgErr						            	,;
					1											,;	 
					0											,;
					NIL											,; 
					NIL											,; 
					NIL											,; 
					NIL											,; 
					NIL											,; 
					{cMsgSol}	     ;
				)

			lRet	:= .F.	

		Endif

	Endif

	aEval( aAreas	,{|x| FWRestArea(x)} )
Return(lRet)
/*/{Protheus.doc} LinPostGrid
		Validação da Linha - LINHAOK

@type  	User Function
@author Alexandre Caetano
@since 	13/08/2025
@param	oGridModel	,object		,Objeto Grid
		nLine		,numeric	,Linha
@return lRet		,logical	,.T. - OK
								 .F. - Falha
/*/
Static Function LinPostGrid(oGridModel, nLine)
	Local cUsuari	as character
	Local cLayP02	as character
	Local lRet		as logical
	Local n_Lin		as numeric

	lRet			:= .t.
	cLayP02			:= FwFldGet("P41_LAYP02")
	cUsuari			:= oGridModel:GetValue( "P41_USUARI"	,nLine )

	if empty( cLayP02 )

		cMsgErr		:= 	"Layout não informado!"

		cMsgSol 	:= 	"Informe um Layout existente. " + CRLF +;
						"Utilize a telcla F3 para selecionar o Layout desejado"

		Help(	NIL											,; 
				NIL											,;
				"P41MASTER"				                	,;
				NIL											,; 
				cMsgErr						            	,;
				1											,;	 
				0											,;
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				{cMsgSol}	     ;
			)

		lRet		:= .f.

	Else

		oGridModel:SetValue( "P41_ID"		,FWUUIDV1() 					)
		oGridModel:SetValue( "P41_LAYP02"	,cLayP02 						)
		oGridModel:SetValue( "P41_USUALT"	,RetCodUsr() 					)
		oGridModel:SetValue( "P41_STAMP"	,DtoS(date()) + "-" + time() 	)

	Endif

	if Empty( cUsuari )

		cMsgErr		:= 	"O campo Usuário é obrigatório"

		cMsgSol 	:= 	"Informe um Usuário existente. " + CRLF +;
						"Utilize a telcla F3 para selecionar o Usuário desejado"

		Help(	NIL											,; 
				NIL											,;
				"P41MASTER"				                	,;
				NIL											,; 
				cMsgErr						            	,;
				1											,;	 
				0											,;
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				NIL											,; 
				{cMsgSol}	     ;
			)

		lRet		:= .f.

	Else

		If UsrExist(cUsuari)

			For n_Lin := 1 To oGridModel:Length()
			
				oGridModel:GoLine( n_Lin )

				if oGridModel:GetValue( "P41_USUARI"	,n_Lin ) == cUsuari .and. n_Lin <> nLine

					cMsgErr	:= 	"Já existem permissões para o usuário " + cUsuari + CRLF +;
									"Linha -" + Strzero( n_Lin	,4 )


					cMsgSol := 	"Se necessário realize a alteração do usuário na linha indicada"

					Help(	NIL											,; 
							NIL											,;
							"P41MASTER"				                	,;
							NIL											,; 
							cMsgErr						            	,;
							1											,;	 
							0											,;
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							{cMsgSol}	     ;
						)

					lRet	:= .f.

					Exit

				Endif
				
			Next n_Lin
		
			oGridModel:GoLine(nLine)	

		Else

			cMsgErr			:= 	"Usuário não localizado!"									

			cMsgSol 		:= 	"Utilize a telcla F3 para selecionar o Usuário desejado"

			Help(	NIL											,; 
					NIL											,;
					"P41MASTER"				                	,;
					NIL											,; 
					cMsgErr						            	,;
					1											,;	 
					0											,;
					NIL											,; 
					NIL											,; 
					NIL											,; 
					NIL											,; 
					NIL											,; 
					{cMsgSol}	     ;
				)

			lRet			:= .f.

		Endif

	Endif
	
Return(lRet)
/*/{Protheus.doc} F0102523
		Gatilho do campo P41_USUARI
		Executado pelo SX7

@type  	User Function
@author Alexandre Caetano
@since 	13/08/2025
@param	
@return cRet		,character	,.T. - OK
								 .F. - Falha
/*/
User Function F0102523()
	Local cRet		as character
	Local cCodusu	as character

	cRet 	:= ""

	cCodusu	:= FwFldGet("P41_USUARI")
	cRet 	:= UsrRetName(cCodusu)
	
Return(cRet)
/*/{Protheus.doc} F0102524
		Gatilho do campo P41_LAYP02
		Executado pelo SX7

@type  	User Function
@author Alexandre Caetano
@since 	13/08/2025
@param	
@return cRet		,character	,.T. - OK
								 .F. - Falha
/*/
User Function F0102524()
	Local cRet		as character
	Local cLayP02	as character
	
	cRet 			:= ""
	cLayP02			:= FwFldGet("P41_LAYP02")
	cRet			:= Posicione("P02",1,FWxFilial("P02")+cLayP02,"P02_DESC")
	
Return(cRet)
