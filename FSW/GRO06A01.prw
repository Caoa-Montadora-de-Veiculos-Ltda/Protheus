#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"

/*
+----------------------------------------------------------------------------+
!                             FICHA TECNICA DO PROGRAMA                      !
+----------------------------------------------------------------------------+
!Programa          ! GRO06A01                                                !
+------------------+---------------------------------------------------------+
!Descricao         ! Tela para cadastro de Layout para importação de extrato.!
+------------------+---------------------------------------------------------+
!Autor             ! Alan Oliveira - Toat                                    !
+------------------+---------------------------------------------------------+
!Data de Criacao   ! 02/2023                                                 !
+------------------+---------------------------------------------------------+
!Alteracao         ! 04/11/2026 - TOTVS: grade sem limite de linhas (incluir  !
!                  ! e excluir), opcao Completar posicoes (U_GRO06A07) e      !
!                  ! validacao do nome do campo, sem repetir no layout.       !
+------------------+---------------------------------------------------------+
*/

User Function GRO06A01()

	Local aArea      := FWGetArea()
	Local oBrowse
	Local cFiltroBrw := ""
	Private aRotina  := {}

	Private cTitulo    := "Layout Conciliação"
	Private cCamposChv := "P16_CODIGO;P16_DESCRI;P16_TIPOAR;P16_TRANSA;P16_CABEC;P16_TRAILE;P16_GRUREG;P16_CODTX1;P16_CODTX2;P16_DELIMI;P16_BANCO;P16_FORDAT;P16_BANCOB;P16_AGENCB;P16_CONTA;P16_ACAO;P16_DISP;P16_CLIENT;P16_LOJA;P16_NATURE;P16_PREFIX;P16_TIPO;P16_TAXA"
	Private cTabPai    := "P16"

	CHKFILE("P16")

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cTabPai)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()

	cFiltroBrw := ' P16_IDSEQ == "001" '
	oBrowse:SetFilterDefault( cFiltroBrw )
	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return(Nil)

Static Function MenuDef()

	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Pesquisar"  ACTION 'PesqBrw' 		    OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" ACTION "VIEWDEF.GRO06A01" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    ACTION "VIEWDEF.GRO06A01" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    ACTION "VIEWDEF.GRO06A01" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    ACTION "VIEWDEF.GRO06A01" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Completar posições" ACTION "U_GRO06A07" OPERATION 4 ACCESS 0

Return(aRotina)

Static Function ModelDef()
	Local oStruPai   := FWFormStruct(1, cTabPai, {|cCampo| Alltrim(cCampo) $ cCamposChv})
	Local oStruFilho := FWFormStruct(1, cTabPai)
	Local aRelation  := {}
	Local oModel
	Local bInitDado	 := {|oModel|SetModAct(oModel)}
	Local bPreValid  := Nil
	Local bPosValid	 := {|oModel|sfPosValOK(oModel)}
	Local bCommit    := Nil
	Local bCancel    := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New('PE06A01',bPreValid, bPosValid,bCommit,bCancel)
	oModel:AddFields("P16MASTER", /*cOwner*/, oStruPai)
	oModel:AddGrid("P16DETAIL","P16MASTER",oStruFilho,/*bLinePre*/, /*bLinePost*/,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,/*bLoad - Carga do modelo manualmente*/)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("P16MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:GetModel("P16DETAIL"):SetDescription( "Grid de - " + cTitulo)
	oModel:SetPrimaryKey({})

	//Fazendo o relacionamento
	aAdd(aRelation, {"P16_FILIAL"  ,"FWxFilial('P16')"} )
	aAdd(aRelation, {"P16_CODIGO"  ,"P16_CODIGO"   })
	aAdd(aRelation, {"P16_DESCRI" ,"P16_DESCRI"  })
	aAdd(aRelation, {"P16_TIPOAR" ,"P16_TIPOAR"  })
	aAdd(aRelation, {"P16_TRANSA" ,"P16_TRANSA"  })
	aAdd(aRelation, {"P16_CABEC"   ,"P16_CABEC"    })
	aAdd(aRelation, {"P16_TRAILE" ,"P16_TRAILE"  })
	aAdd(aRelation, {"P16_GRUREG"  ,"P16_GRUREG"   })
	aAdd(aRelation, {"P16_CODTX1" ,"P16_CODTX1"  })
	aAdd(aRelation, {"P16_CODTX2" ,"P16_CODTX2"  })
	aAdd(aRelation, {"P16_DELIMI" ,"P16_DELIMI"  })
	aAdd(aRelation, {"P16_BANCO"   ,"P16_BANCO"    })
	aAdd(aRelation, {"P16_FORDAT" ,"P16_FORDAT"  })
	aAdd(aRelation, {"P16_BANCOB" ,"P16_BANCOB"  })
	aAdd(aRelation, {"P16_AGENCB" ,"P16_AGENCB"  })
	aAdd(aRelation, {"P16_CONTA"   ,"P16_CONTA"    })
	aAdd(aRelation, {"P16_ACAO"    ,"P16_ACAO"     })
	aAdd(aRelation, {"P16_DISP"    ,"P16_DISP"     })
	//aAdd(aRelation, {"P16_CLIENT" ,"P16_CLIENT"  })
	//aAdd(aRelation, {"P16_LOJA"    ,"P16_LOJA"     })
	//aAdd(aRelation, {"P16_NATURE" ,"P16_NATURE"  })
	//aAdd(aRelation, {"P16_PREFIX" ,"P16_PREFIX"  })
	aAdd(aRelation, {"P16_TIPO"    ,"P16_TIPO"     })
	aAdd(aRelation, {"P16_TAXA"    ,"P16_TAXA"     })

	oModel:SetRelation("P16DETAIL", aRelation, P16->(IndexKey(1)))

	//Definindo campos unicos da linha
	oModel:GetModel("P16DETAIL"):SetUniqueLine({'P16_IDSEQ'})

	oModel:SetActivate(bInitDado)

Return(oModel)

Static Function ViewDef()

	Local oModel     := FWLoadModel("GRO06A01")
	Local oStruPai   := FWFormStruct(2, cTabPai, {|cCampo| Alltrim(cCampo) $ cCamposChv})
	Local oStruFilho := FWFormStruct(2, cTabPai, {|cCampo| ! Alltrim(cCampo) $ cCamposChv})
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P16", oStruPai, "P16MASTER")
	oView:AddGrid("GRID_P16",  oStruFilho,  "P16DETAIL")

	//Partes da tela
	oView:CreateHorizontalBox("CABEC", 50)
	oView:CreateHorizontalBox("GRID", 50)
	oView:SetOwnerView("VIEW_P16", "CABEC")
	oView:SetOwnerView("GRID_P16", "GRID")

	//Titulos
	oView:EnableTitleView("VIEW_P16", "Cabecalho - P16")
	oView:EnableTitleView("GRID_P16", "Grid - P16")

	//Adicionando campo incremental na grid
	oView:AddIncrementField("GRID_P16", "P16_IDSEQ")

Return(oView)

/*
Função que monta os campos Da GET.
*/
Static Function SetModAct(oModel)

	Local nOperation := oModel:GetOperation()
	Local oModel1    := oModel:GetModel("P16MASTER")
	Local oModelGrid := oModel:GetModel("P16DETAIL")
	Local cCodigo    := ""

	oModelGrid:SetNoInsertLine( .F. )
	oModelGrid:SetNoDeleteLine( .F. )

	If nOperation == MODEL_OPERATION_INSERT

		cCodigo := oModel1:GetValue('P16_CODIGO')

		oModelGrid:GoLine(1)
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "001" )
		oModelGrid:SetValue("P16_CAMPO"    , "DATA" )
		oModelGrid:SetValue("P16_CAMDES"  , "Data Transação" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "002" )
		oModelGrid:SetValue("P16_CAMPO"    , "NSU" )
		oModelGrid:SetValue("P16_CAMDES"   , "NSU" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "003" )
		oModelGrid:SetValue("P16_CAMPO"    , "BRUTO" )
		oModelGrid:SetValue("P16_CAMDES"  , "R$ Valor bruto" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "004" )
		oModelGrid:SetValue("P16_CAMPO"    , "TX1" )
		oModelGrid:SetValue("P16_CAMDES"  , "R$ Taxa acessórios 1" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "005" )
		oModelGrid:SetValue("P16_CAMPO"    , "TX2" )
		oModelGrid:SetValue("P16_CAMDES"  , "R$ Taxa acessórios 2" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "006" )
		oModelGrid:SetValue("P16_CAMPO"    , "VALOR" )
		oModelGrid:SetValue("P16_CAMDES"   , "R$ Valor Liquido" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "007" )
		oModelGrid:SetValue("P16_CAMPO"    , "STATUS" )
		oModelGrid:SetValue("P16_CAMDES"   , "Status do lancamento" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:AddLine()
		oModelGrid:SetValue("P16_CODIGO"   , cCodigo )
		oModelGrid:SetValue("P16_IDSEQ"    , "008" )
		oModelGrid:SetValue("P16_CAMPO"    , "IDPORTAL" )
		oModelGrid:SetValue("P16_CAMDES"   , "Numero Portal" )
		oModelGrid:SetValue("P16_POSCSV"   , 0 )
		oModelGrid:SetValue("P16_POSDE"    , 0 )
		oModelGrid:SetValue("P16_POSATE"   , 0 )

		oModelGrid:GoLine(1)

	EndIf

	//04/11/2026: a grade fica livre para incluir e excluir linhas. As 8 linhas acima
	//são só a sugestão inicial na inclusão; cada layout tem o seu número de posições.

Return()

/*
Função que valida os campos do cadastro de layout.
*/
Static Function sfPosValOK(oModel)

	Local lRet 	     := .T.
	Local oModel1    := oModel:GetModel("P16MASTER")
	Local oModelGrid := oModel:GetModel("P16DETAIL")
	Local nI		 := 1
	Local cItem      := ""
	Local cCodVa     := ""
	Local cCampo     := ""
	Local cJaUsados  := "|"

	// Se já existir a chave no banco de dados no momento do commit, a rotina
	If (oModel:GetOperation() == MODEL_OPERATION_INSERT)
		If (!ExistChav("P16", oModel1:GetValue("P16_CODIGO")))
			Help( ,, 'Help',"sfPosValOK", "Chave duplicada!", 1, 0 )
			lRet := .F.
		EndIf
	EndIf

	If lRet

		If Empty(oModel1:GetValue("P16_DESCRI"))

			Help( ,, 'Help',"sfPosValOK","Favor informar a descrição do arquivo.", 1, 0 )

			lRet := .F.

		Endif

		If Empty(oModel1:GetValue("P16_BANCO"))

			Help( ,, 'Help',"sfPosValOK","Favor informar o banco do arquivo.", 1, 0 )

			lRet := .F.

		Endif

		If Empty(oModel1:GetValue("P16_FORDAT"))

			Help( ,, 'Help',"sfPosValOK","Favor informar o formato da data.", 1, 0 )

			lRet := .F.

		Endif

	EndIf

	If lRet

		If !(Empty(oModel1:GetValue("P16_CODTX1")))

			cCodVa := oModel1:GetValue("P16_CODTX1")
			FKC->(DbSelectArea("FKC"))
			FKC->(dbSetOrder(1))
			If FKC->(DbSeek(xFilial("FKC")+ cCodVa))
				If !(FKC->FKC_RECPAG $ ("2/3") )
					lRet	:= .F.
					Help(,,"Help","sfPosValOK","Código Acessório 1, só sao aceitos do tipo ambos ou a receber",1,0)
				EndIf
			Else
				lRet	:= .F.
				Help(,,"Help","sfPosValOK","Código Acessório 1 Informado não cadastrado. Por favor, verifique.",1,0)
			EndIf

			FKC->(DbCloseArea())

		Endif

	EndIf

	If lRet

		If oModel:GetOperation() <> MODEL_OPERATION_DELETE

			For nI	:= 1 to oModelGrid:Length()

				oModelGrid:GoLine(nI)

				If oModelGrid:IsDeleted()
					Loop
				EndIf

				cItem  := oModelGrid:GetValue('P16_IDSEQ')
				cCampo := Upper(Alltrim(oModelGrid:GetValue('P16_CAMPO')))

				If Empty(cCampo)
					Help( ,, 'Help',"sfPosValOK","Item " + cItem + " sem o nome do campo. Favor informar.", 1, 0 )
					lRet := .F.
					Exit
				EndIf

				//Os programas de leitura buscam a posição pelo nome: o nome não pode repetir no layout
				If ("|" + cCampo + "|") $ cJaUsados
					Help( ,, 'Help',"sfPosValOK","Campo " + cCampo + " repetido no layout (item " + cItem + "). Cada campo só pode aparecer uma vez.", 1, 0 )
					lRet := .F.
					Exit
				EndIf
				cJaUsados += cCampo + "|"


				If Empty(oModelGrid:GetValue('P16_POSCSV')) .And. !(Alltrim(oModelGrid:GetValue('P16_CAMPO'))$ ("TX1/STATUS")) .And. !Empty(oModel1:GetValue("P16_DELIMI"))
					Help( ,, 'Help',"sfPosValOK","Item " + cItem + " com posição em branco. Favor informar.", 1, 0 )
					lRet := .F.
					Exit
				Endif

				If Alltrim(oModelGrid:GetValue('P16_CAMPO')) == "TX1" .And. oModelGrid:GetValue('P16_POSCSV') > 0 .And. Empty(oModel1:GetValue("P16_CODTX1")) .And. !Empty(oModel1:GetValue("P16_DELIMI"))
					Help( ,, 'Help',"sfPosValOK","Código Acessório 1 não Informado. Por favor, verifique.", 1, 0 )
					lRet := .F.
					Exit
				Endif


				If Empty(oModel1:GetValue("P16_DELIMI")) .AND. ( Empty(oModelGrid:GetValue('P16_POSDE')) .Or. Empty(oModelGrid:GetValue('P16_POSATE') ))
					Help( ,, 'Help',"sfPosValOK","Posição de/ate não Informado. Por favor, verifique.", 1, 0 )
					lRet := .F.
					Exit
				Endif

			Next

		ElseIf oModel:GetOperation() == MODEL_OPERATION_DELETE

		EndIf

	EndIf

Return(lRet)
