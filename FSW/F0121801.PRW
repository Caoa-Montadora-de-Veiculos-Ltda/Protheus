//Bibliotecas
#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"
/*/{Protheus.doc} F0121801
    Tela de Repatriamento de Pedido CAOA
    GAP ID 218

    Tabela P56

@author Gisele Morais   
@since  22/09/2026          
@version 12.1.2410
@type    User function
@history 18/11/2026; Joni; Chamado 000985: o browse mostra só P56_ACAO = "Repatriamento" (sem os lançamentos
         de Claim, Garantia e Reembolso do EIC09, que usam a mesma P56).
@history 25/11/2026; Joni; Chamado 001010: Outras Ações > Anexar Documento (banco de conhecimento, MsDocument pelo U_F01218AN).
/*/
User Function F0121801()
    Local oBrowse := Nil   

    //Criacao do objeto Browse
    oBrowse := FWMBrowse():New()

    //Seta o Alias Browse
    oBrowse:SetAlias("P56")

    //Seta a descricao do Browse
    oBrowse:SetDescription("Repatriamento de Pedido")
    oBrowse:SetMenuDef("F0121801")
	oBrowse:SetMainProc("F0121801")

    //Chamado 000985 (18/11/2026): só os lançamentos da ação Repatriamento (a P56 também guarda Claim, Garantia e Reembolso do EIC09)
    oBrowse:SetFilterDefault("AllTrim(P56_ACAO) == 'Repatriamento'")

    oBrowse:AddLegend( " Empty(P56->P56_E1BAIX)"									, "GREEN", "Aberto"     )   //Aberto
    oBrowse:AddLegend( "!Empty(P56->P56_E1BAIX) .and. Empty(P56->P56_USUCOM) "	    , "BLUE" , "Liquidado"  )   //Liquidado
    oBrowse:AddLegend( "!Empty(P56->P56_USUCOM)"								    , "BLACK" ,"Compensado" )   //Compensado

    //Ativa o Browse
    oBrowse:Activate()
    
Return (oBrowse)
/*/{Protheus.doc} MenuDef
Menu de opcoes MVC

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function MenuDef()
    Local aRotina := {}
    
    ADD OPTION aRotina TITLE 'Pesquisar'        ACTION 'PesqBrw'		    OPERATION 1 ACCESS 0
    ADD OPTION aRotina TITLE 'Visualizar'       ACTION 'VIEWDEF.F0121801'   OPERATION 2 ACCESS 0
    ADD OPTION aRotina TITLE 'Incluir'          ACTION 'VIEWDEF.F0121801'   OPERATION 3 ACCESS 0

    ADD OPTION aRotina TITLE 'Alterar'          ACTION 'VIEWDEF.F0121801'   OPERATION 4 ACCESS 0
    
    ADD OPTION aRotina TITLE 'Liquidar'         ACTION 'U_F01218LIQ'        OPERATION 4 ACCESS 0
    ADD OPTION aRotina TITLE 'Estornar Liquidar'ACTION 'U_F01218ELI'        OPERATION 4 ACCESS 0

    ADD OPTION aRotina TITLE 'Excluir'          ACTION 'VIEWDEF.F0121801'   OPERATION 5 ACCESS 0
    ADD OPTION aRotina TITLE 'Legenda'          ACTION 'U_F01218LEG'        OPERATION 8 ACCESS 0

    ADD OPTION aRotina TITLE 'Tarifas/IOF'        ACTION 'U_F0122310(.F.)'    OPERATION 4 ACCESS 0
    //Chamado 001010 (25/11/2026, Joni): anexos do lançamento no banco de conhecimento do Protheus
    ADD OPTION aRotina TITLE 'Anexar Documento' ACTION 'U_F01218AN'         OPERATION 4 ACCESS 0

Return aRotina
/*/{Protheus.doc} ModelDef
Modelo de dados MVC

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function ModelDef()
    Local cCmpP56       :=  "P56_ID|P56_ACAO|P56_PO_NUM|P56_E1NUM|P56_E1PREF|P56_E1PARC|P56_E1TIPO|P56_E1CLIE|P56_E1LOJA|"          +;
                            "P56_NOMCLI|P56_E1XTPS|P56_E1NATU|P56_E1EMIS|P56_E1VENC|P56_E1VREA|P56_E1VALO|P56_E1TXIN|P56_E1MOED|"   +;
                            "P56_DESMOE|P56_E1HIST|P56_OBSINC|P56_CONTRA|P56_E1BAIX|P56_E1TAXA|P56_E1BANC|P56_E1AGEN|P56_E1CONT|"   +;
                            "P56_E1XREF|P56_BXHIST|P56_OBSLIQ|P56_MOTBAI|P56_USUINC|P56_USUALT|P56_USUBAI|P56_USUELQ|P56_USUCOM|"   +;
                            "P56_USUECP|P56_DATCOM|P56_DATECP|P56_VRAZAO|P56_DATELQ|P56_VLCRUZ|P56_DATINC|P56_DATALT|P56_HORALT|"   +;
                            "P56_HORINC|P56_CCUSTO|P56_CONTAB|P56_CLVL|"   //chamado 001061: CC, conta contabil e centro de lucro (UPD)

    Local oStruP56      := FWFormStruct(1,"P56",{|x|  Alltrim(x)+"|" $ cCmpP56} )
    Local bPreValidacao := {|| PreVldP56( oModel )  }
	Local oModel 	    := MPFormModel():New("P56", , {|oModel|ValidaOK(oModel)}, {|oModel| SaveModel( oModel ) } )    

    oModel:SetVldActivate( bPreValidacao )

    // --- ADIÇÃO DO CAMPO VIRTUAL ---
    oStruP56:AddField(                                                                                                                   ;
                        GetSX3Cache("A1_NOME"   ,"X3_TITULO")                                                                           ,; // [01] Titulo
                        'Razao Social'                                                                                                  ,; // [02] Tooltip
                        'P56_VRAZAO'                                                                                                    ,; // [03] Id do Campo
                        GetSX3Cache("A1_NOME"   ,"X3_TIPO")                                                                             ,; // [04] Tipo
                        GetSX3Cache("A1_NOME"   ,"X3_TAMANHO")                                                                          ,; // [05] Tamanho
                        GetSX3Cache("A1_NOME"   ,"X3_DECIMAL")                                                                          ,; // [06] Decimais
                        NIL                                                                                                             ,; // [07] Valid
                        Nil                                                                                                             ,; // [08] When
                        {}                                                                                                              ,; // [09] Valores (Combo)
                        .F.                                                                                                             ,; // [10] Obrigatorio
                        {||  iIf( INCLUI    ,Space( GetSX3Cache("A1_NOME"   ,"X3_TAMANHO") )                                            ,;
                                             Posicione( 'SA1'    ,1 ,FWxFilial('SA1')+P56->P56_E1CLIE+P56->P56_E1LOJA    ,'A1_NOME' )    ;
                                )                                                                                                        ;
                        }                                                                                                               ,; // [11] Init
                        .F.                                                                                                             ,; // [12] Key
                        .F.                                                                                                             ,; // [13] NoUpdate
                        .T.                                                                                                              ; // [14] Virtual (Impede a gravação na base de dados)
                    )

    //Campos de controle interno
    //WHEN
    oStruP56:SetProperty( 'P56_ID'      ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
	oStruP56:SetProperty( 'P56_ACAO'    ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1PREF'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1NUM'   ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1PARC'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1EMIS'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1VENC'  ,MODEL_FIELD_WHEN   ,{|| .T. }                  )
    oStruP56:SetProperty( 'P56_E1VREA'  ,MODEL_FIELD_WHEN   ,{|| .T. }                  )
    oStruP56:SetProperty( 'P56_E1TIPO'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1XTPS'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_PO_NUM'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1CLIE'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1LOJA'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1NATU'  ,MODEL_FIELD_WHEN   ,{|| .T. }                  )
    oStruP56:SetProperty( 'P56_NOMCLI'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1MOED'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_DESMOE'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1VALO'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F.) }   )
    oStruP56:SetProperty( 'P56_E1HIST'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1TXIN'  ,MODEL_FIELD_WHEN   ,{|| If(INCLUI,.T.,.F. )}   )
    oStruP56:SetProperty( 'P56_CONTRA'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1BANC'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1AGEN'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1CONT'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1XREF'  ,MODEL_FIELD_WHEN   ,{|| .T. }                  )
    oStruP56:SetProperty( 'P56_MOTBAI'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_BXHIST'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_OBSLIQ'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1TAXA'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUINC'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUALT'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUBAI'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUELQ'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUCOM'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_USUECP'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_E1BAIX'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_DATCOM'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    oStruP56:SetProperty( 'P56_DATECP'  ,MODEL_FIELD_WHEN   ,{|| .F. }                  )
    
    //OBRIGAT
    oStruP56:SetProperty( 'P56_PO_NUM'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1CLIE'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1LOJA'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1VENC'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1MOED'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1VALO'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1NATU'  ,MODEL_FIELD_OBRIGAT    , .T.                   )
    oStruP56:SetProperty( 'P56_E1NUM'   ,MODEL_FIELD_OBRIGAT    , .T.                   )

    //INICIALIZADOR PADRÃO
    oStruP56:SetProperty( 'P56_ACAO'    ,MODEL_FIELD_INIT   ,{|| "Repatriamento" }      )    
    oStruP56:SetProperty( 'P56_USUINC'  ,MODEL_FIELD_INIT   ,{|| iIf(INCLUI ,RetCodUsr()    ,P56->P56_USUINC) } )
  
    //VALID
    oStruP56:SetProperty( 'P56_E1VENC'  ,MODEL_FIELD_VALID  ,{|| oModel:GetValue('MODEL_P56','P56_E1VENC')  >= oModel:GetValue('MODEL_P56','P56_E1EMIS') }  )
    oStruP56:SetProperty( 'P56_E1VREA'  ,MODEL_FIELD_VALID  ,{|| oModel:GetValue('MODEL_P56','P56_E1VREA')  >= oModel:GetValue('MODEL_P56','P56_E1VENC') }  )
    oStruP56:SetProperty( 'P56_PO_NUM'  ,MODEL_FIELD_VALID  ,{|| U_F01218PO( oModel:GetValue('MODEL_P56','P56_PO_NUM') ) }                                  )

    //GATILHOS
    oStruP56:AddTrigger("P56_PO_NUM","P56_E1MOED", { || .T. }   ,{|| MoedaPO( oModel:GetValue('MODEL_P56','P56_PO_NUM'))                                        }   )
    oStruP56:AddTrigger("P56_PO_NUM","P56_E1HIST", { || .T. }   ,{|| "REPATR|PI:" + ALLTRIM(oModel:GetValue('MODEL_P56','P56_PO_NUM')) + " |US:" + RetCodUsr()  }   )
    oStruP56:AddTrigger("P56_E1VENC","P56_E1VREA", { || .T. }   ,{|| DataValida( oModel:GetValue('MODEL_P56','P56_E1VENC'), .T.)                                }   )
    
    //NOME DO CLIENTE
    oStruP56:AddTrigger("P56_E1CLIE","P56_E1LOJA", { || .T. }   ,{|| Space(GetSX3Cache("A1_LOJA"    ,"X3_TAMANHO"   )   ) } )
    oStruP56:AddTrigger("P56_E1CLIE","P56_NOMCLI", { || .T. }   ,{|| Space(GetSX3Cache("A1_NREDUZ"  ,"X3_TAMANHO"   )   ) } )
    oStruP56:AddTrigger("P56_E1CLIE","P56_VRAZAO", { || .T. }   ,{|| Space(GetSX3Cache("A1_NOME"    ,"X3_TAMANHO"   )   ) } )

    oStruP56:AddTrigger("P56_E1LOJA","P56_NOMCLI", { || .T. }   ,{|| iIf( Empty( oModel:GetValue('MODEL_P56','P56_E1LOJA') )        ,;
                                                                            Space(GetSX3Cache("A1_NREDUZ"   ,"X3_TAMANHO") )        ,;
                                                                            Posicione( 'SA1'    ,1 ,FWxFilial('SA1')                +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1CLIE')           +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1LOJA')           ,; 
                                                                                'A1_NREDUZ'                                          ;
                                                                                     )                                               ;  
                                                                        )                                                            ;
                                                                  }                                                                  ;
                        )
    
    oStruP56:AddTrigger("P56_E1LOJA","P56_VRAZAO", { || .T. }   ,{|| iIf( Empty( oModel:GetValue('MODEL_P56','P56_E1LOJA') )        ,;
                                                                            Space(GetSX3Cache("A1_NOME"   ,"X3_TAMANHO") )          ,;
                                                                            Posicione( 'SA1'    ,1 ,FWxFilial('SA1')                +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1CLIE')           +;
                                                                                oModel:GetValue('MODEL_P56','P56_E1LOJA')           ,; 
                                                                                'A1_NOME'                                            ;
                                                                                     )                                               ;  
                                                                        )                                                            ;
                                                                  }                                                                  ;
                        )
    
    //DESCRIÇÃO MOEDA
    oStruP56:AddTrigger("P56_E1MOED","P56_DESMOE", { || .T. }   ,{|| Posicione( 'SYF'    , 1 ,FWxFilial('SYF')                      +;
                                                                                 oModel:GetValue('MODEL_P56','P56_E1MOED')          ,;
                                                                                'YF_DESC_SI'                                         ;
                                                                              )                                                      ;
                                                                  }                                                                  ;
                        )

    oStruP56:AddTrigger("P56_E1MOED","P56_E1TXIN", { || .T. }   ,{|| RecMoeda(dDataBase, Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT')) }   )

    oStruP56:AddTrigger("P56_E1VALO","P56_VLCRUZ", { || .T. }   ,{|| oModel:GetValue('MODEL_P56','P56_E1VALO')*oModel:GetValue('MODEL_P56','P56_E1TXIN')  }   )
    oStruP56:AddTrigger("P56_E1TXIN","P56_VLCRUZ", { || .T. }   ,{|| oModel:GetValue('MODEL_P56','P56_E1VALO')*oModel:GetValue('MODEL_P56','P56_E1TXIN')  }   )
 
    //Adicionando a estrutura ao modelo
    oModel:AddFields('MODEL_P56', /*cOwner*/ , oStruP56)

	//Definindo a chave primaria do modelo
    oModel:GetModel('MODEL_P56'):SetPrimaryKey({"P56_FILIAL", "P56_ID"})

    // Adiciona a descricao do Modelo de Dados
	oModel:SetDescription("Repatriamento de Pedido")

Return oModel
/*/{Protheus.doc} ViewDef
    Visualizacao de dados MVC

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function ViewDef()   
    Local oModel        := FWLoadModel('F0121801')
    Local cCmpP56       :=  "P56_ID|P56_ACAO|P56_PO_NUM|P56_E1NUM|P56_E1PREF|P56_E1PARC|P56_E1TIPO|P56_E1CLIE|P56_E1LOJA|" +;
                            "P56_NOMCLI|P56_E1XTPS|P56_E1NATU|P56_E1EMIS|P56_E1VENC|P56_E1VREA|P56_E1VALO|P56_E1TXIN|P56_E1MOED|" +;
                            "P56_DESMOE|P56_E1HIST|P56_OBSINC|P56_CONTRA|P56_E1BAIX|P56_E1TAXA|P56_E1BANC|P56_E1AGEN|P56_E1CONT|" +;
                            "P56_E1XREF|P56_BXHIST|P56_OBSLIQ|P56_MOTBAI|P56_USUINC|P56_USUALT|P56_USUBAI|P56_USUELQ|P56_USUCOM|" +;
                            "P56_USUECP|P56_DATCOM|P56_DATECP|P56_VRAZAO|P56_DATELQ|P56_VLCRUZ|P56_DATINC|P56_DATALT|P56_HORALT|" +;
                            "P56_HORINC|P56_CCUSTO|P56_CONTAB|P56_CLVL|"   //chamado 001061: CC, conta contabil e centro de lucro (UPD)

    Local oStruP56      := FwFormStruct(2, "P56" ,{|x|  Alltrim(x)+"|" $ cCmpP56} )
    Local oView         := FWFormView():New()

    // --- ADIÇÃO DO CAMPO VIRTUAL NA VIEW ---
    oStruP56:AddField(	"P56_VRAZAO"        ,;  	    // [01]  C   Nome do Campo
						"13"                ,;          // [02]  C   Ordem
						"Razao Social"      ,;          // [03]  C   Titulo do campo 
						"Razao Social"      ,;          // [04]  C   Descricao do campo 
						Nil                 ,;          // [05]  A   Array com Help
						"GET"               ,;          // [06]  C   Tipo do campo
						"@!"                ,;          // [07]  C   Picture
						Nil                 ,;          // [08]  B   Bloco de PictTre Var
						Nil                 ,;          // [09]  C   Consulta F3
						.F.                 ,;          // [10]  L   Indica se o campo é alteravel
						Nil                 ,;          // [11]  C   Pasta do campo
						Nil                 ,;          // [12]  C   Agrupamento do campo
						Nil                 ,;          // [13]  A   Lista de valores permitido do campo (Combo)
						Nil                 ,;          // [14]  N   Tamanho maximo da maior opção do combo
						                    ,;			// [15]  C   Inicializador de Browse
						.T.                 ,;          // [16]  L   Indica se o campo é virtual
						Nil                 ,;          // [17]  C   Picture Variavel
						Nil                  ;          // [18]  L   Indica pulo de linha após o campo
                    )                                

    //Agrupamentos de Campos
    oStruP56:AddGroup( 'GRUPO01', 'Repatriamento'   , '', 1 )
    oStruP56:AddGroup( 'GRUPO02', 'Liquidação'      , '', 1 ) 
    oStruP56:AddGroup( 'GRUPO03', 'Compensação'     , '', 1 ) 

    //Propriedades dos campos da estrutura, cada campo no seu grupo
    oStruP56:SetProperty( '*'		    ,   MVC_VIEW_GROUP_NUMBER, 'GRUPO01' )

    oStruP56:SetProperty( 'P56_CONTRA' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_E1BANC' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_E1AGEN' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_E1CONT' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_MOTBAI' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )    
    oStruP56:SetProperty( 'P56_E1TAXA' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_BXHIST' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )	
    oStruP56:SetProperty( 'P56_OBSLIQ' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_E1BAIX' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_USUBAI' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_DATELQ' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    oStruP56:SetProperty( 'P56_USUELQ' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO02' )
    
    oStruP56:SetProperty( 'P56_USUCOM' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO03' )
    oStruP56:SetProperty( 'P56_DATCOM' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO03' )
    oStruP56:SetProperty( 'P56_DATECP' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO03' )
    oStruP56:SetProperty( 'P56_USUECP' ,	MVC_VIEW_GROUP_NUMBER, 'GRUPO03' )
    
    oView:SetModel(oModel)
    oView:SetContinuousForm(.T.)

    //Estrutura da View
	oView:AddField('VIEW_P56', oStruP56, 'MODEL_P56')
    
    //Titulos
    oView:EnableTitleView('VIEW_P56', 'Repatriamento de Pedido')
	
    //Box de Titular e Documentos
    oView:CreateHorizontalBox('FIELDSP56', 100) 
    
    //Amarrando a view com as box
	oView:SetOwnerView('VIEW_P56','FIELDSP56')
	
    //Remover campos de controle interno
    oStruP56:RemoveField("P56_ID")
    oStruP56:RemoveField("P56_WBHAWB") //ID do processo de cambio compensado
    oStruP56:RemoveField("P56_WBEVEN") //Evento do processo de cambio compensado
    oStruP56:RemoveField("P56_WBPARC") //Parcela do processo de cambio compensado    
    oStruP56:RemoveField("P56_HORINC")
    oStruP56:RemoveField("P56_HORALT")

    If FieldPos("P56_E1DESC") > 0 .Or. FieldPos("P56_STATUS") > 0 .Or. FieldPos("P56_DESSTA") > 0
        oStruP56:RemoveField("P56_E1DESC")
        oStruP56:RemoveField("P56_STATUS")
        oStruP56:RemoveField("P56_DESSTA")
    EndIf

Return oView
//-------------------------------------------------------------------
/*/{Protheus.doc} PreVldP56

@author     Alexandre Caetano
@since      02/10/2026
@version    12.1.2510
/*/
//-------------------------------------------------------------------
Static Function PreVldP56( oModel as object )
    Local lRet      as logical
    Local cMsgErr   as character
    Local cMsgSol   as character
    Local INCLUI   as logical
    Local ALTERA   as logical

    INCLUI         := oModel:GetOperation() == MODEL_OPERATION_INSERT
    ALTERA         := oModel:GetOperation() == MODEL_OPERATION_UPDATE
    lRet            := .T.
    cMsgErr         := ""
    cMsgSol         := ""           

    If ( ( ALTERA .or. ( !INCLUI .and. !ALTERA) ) .and. !Empty( P56->P56_E1BAIX ) ) .and. oModel:GetOperation() <> MODEL_OPERATION_VIEW
    
        lRet := .F.

        cMsgErr         :=  " "                                                     + CRLF +;                                
                            "Não é possível realizar manutenções neste processo"    + CRLF 
                                                    
        cMsgSol         :=  "Somente processos com Status 'Em Aberto', podem sofrer manutenções"

        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
            )

    Endif

Return(lRet)
/*/{Protheus.doc} ValidaOK
    Funcao para validar campos

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function ValidaOK( oModel )
	Local lRet		    := .T.
    Local cUserBaixa    := ""
    Local cUserComp     := ""
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"

    If ( oModel:GetOperation() == MODEL_OPERATION_INSERT )
      
        If Empty(AllTrim(oModel:GetValue( 'MODEL_P56','P56_E1XTPS')))
            
            cHelpMsg := "A natureza informada deve conter o Tipo Doc. CAOA!"
            cHelpSol := ""
              
            lRet := .F.
        EndIf 

    ElseIf ( oModel:GetOperation() == MODEL_OPERATION_UPDATE )

        If !Empty(oModel:GetValue('MODEL_P56','P56_USUBAI'))
            
            cHelpMsg := "Após repatriamento liquidado não pode alterar cadastro!"
            cHelpSol := ""
        
            lRet := .F.
        EndIf

    ElseIf ( oModel:GetOperation() == MODEL_OPERATION_DELETE )

        cUserBaixa := oModel:GetValue('MODEL_P56','P56_USUBAI')
        cUserComp := oModel:GetValue('MODEL_P56','P56_USUCOM')

        If !Empty(cUserComp)
            
            cHelpMsg := "Após repatriamento compensado não pode excluir cadastro!"
            cHelpSol := ""
        
            lRet := .F.

        ElseIf !Empty(cUserBaixa)
            
            cHelpMsg := "Após repatriamento liquidado não pode excluir cadastro!"
            cHelpSol := ""
        
            lRet := .F.
        EndIf

    EndIf

    If !lRet
        Help(NIL,NIL,cHelpTipo,NIL,cHelpMsg,1,0,NIL,NIL,NIL,NIL,.F.,{cHelpSol})
    Endif

Return lRet 
/*/{Protheus.doc} SaveModel
    Funcao para validar e gravar o modelo

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function SaveModel( oModel )
    Local aRet          := {}  
    Local lRet          := .F.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := ""    
    
    If ( oModel:GetOperation() == MODEL_OPERATION_INSERT )
               
        FwMsgRun(,{ || aRet := INCP56() }, "Aguarde","Inclusão de título Repatriamento de Pedido")

        if aRet[1]
            oModel:LoadValue( 'MODEL_P56','P56_E1NUM' ,aRet[2] )
            lRet := .T.
        Else
            lRet := .F.          
        Endif
               
    ElseIf ( oModel:GetOperation() == MODEL_OPERATION_UPDATE )

        FwMsgRun(,{ || aRet := AltP56() }, "Aguarde","Alteração de título Repatriamento de Pedido")

        If aRet[1]
            lRet    := .T.
            oModel:LoadValue('MODEL_P56','P56_DATALT', date())
            oModel:LoadValue('MODEL_P56','P56_HORALT', Left(Time(),5))
            oModel:LoadValue('MODEL_P56','P56_USUALT', RetCodUsr())
        Else
            lRet := .F.                
        Endif
        
    ElseIf ( oModel:GetOperation() == MODEL_OPERATION_DELETE )

        If Empty(oModel:GetValue('MODEL_P56','P56_USUBAI'))
            FwMsgRun(,{ || lRet := ExcP56() }, "Aguarde","Exclusão de título Repatriamento de Pedido")
        Else
            
            cHelpMsg := "Título a receber possui registro de baixa"
            cHelpSol := "Não é possível excluir Título baixado"
            cHelpTipo:= "Atenção"
    
            Help(NIL,NIL,cHelpTipo,NIL,cHelpMsg,1,0,NIL,NIL,NIL,NIL,.F.,{cHelpSol})
        EndIf         
    EndIf
    
    If lRet
        FWFormCommit( oModel )
    Endif

Return(lRet) 
/*/{Protheus.doc} INCP56
    Titulo de inclusao de Repatriamento de Pedido

    Define a operacao que sera realizada na rotina. 
    3: Inclusao
    4: Alteracao
    5: Exclusao

@author Gisele Morais   
@since  25/09/2026          
/*/
Static Function INCP56()
    Local aArea             := FWGetArea()
    LOcal aAreaSE1          := SE1->( FWGetArea() )
    Local oModel            := FWModelActive()
    Local aTitulo           := {}
    Local aRet              := {}
    Local cFilP56           := FwxFilial("SE1")
    Local cPrefixo          := oModel:GetValue('MODEL_P56','P56_E1PREF')
    Local cTitulo           := oModel:GetValue('MODEL_P56','P56_E1NUM')
    Local cParcela          := oModel:GetValue('MODEL_P56','P56_E1PARC')
    Local cTipo             := oModel:GetValue('MODEL_P56','P56_E1TIPO')
    Local cTpDcCAOA         := oModel:GetValue('MODEL_P56','P56_E1XTPS')
    Local cNatureza         := oModel:GetValue('MODEL_P56','P56_E1NATU')
    Local cCliente          := oModel:GetValue('MODEL_P56','P56_E1CLIE')     
    Local cLoja             := oModel:GetValue('MODEL_P56','P56_E1LOJA')     
    Local dEmissao          := oModel:GetValue('MODEL_P56','P56_E1EMIS')     
    Local dVencto           := oModel:GetValue('MODEL_P56','P56_E1VENC')    
    Local dVencReal         := oModel:GetValue('MODEL_P56','P56_E1VREA')
    Local nValor            := oModel:GetValue('MODEL_P56','P56_E1VALO')
    Local cNumPO            := AllTrim(oModel:GetValue('MODEL_P56','P56_PO_NUM'))
    Local cHistorico        := "REPATR|PI:" + cNumPO + "  |US:" + RetCodUsr()
    Local nMoeda            := Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT')
    Local nTaxaMoeda        := oModel:GetValue('MODEL_P56','P56_E1TXIN')
    Local cReferencia       := oModel:GetValue('MODEL_P56','P56_E1XREF')    
    Local cAuxObs           := DtoC(dDataBase)+" - "+Left(Time(),5)+" - "+RetCodUsr()+" - INCLUSÃO: " + CRLF
    Local cObservacao       := cAuxObs + oModel:GetValue('MODEL_P56','P56_OBSINC')
    Local aLogErro          := {}
	Local nAux              := 0 
	Local cMsgLog           := ""
    Local cHelpMsg          := ""
    Local cHelpSol          := ""
    Local cHelpTipo         := ""
        
    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T. // Variavel de Controle do GetAutoGRLog    

    If nTaxaMoeda == 0

        nTaxaMoeda := RecMoeda(dDataBase, Posicione('SYF', 1, FWxFilial('SYF') + oModel:GetValue('MODEL_P56','P56_E1MOED'),'YF_MOEFAT'))
        oModel:LoadValue( 'MODEL_P56','P56_E1TXIN' ,nTaxaMoeda )
    EndIf 

    //Inclusao de titulo no contas a receber 
    aTitulo := {    { "E1_FILIAL"   ,cFilP56                                ,NIL }  ,;
                    { "E1_PREFIXO"  ,cPrefixo                               ,NIL }  ,;
                    { "E1_NUM"      ,cTitulo                                ,NIL }  ,;
                    { "E1_PARCELA"  ,cParcela                               ,NIL }  ,;
                    { "E1_TIPO"     ,cTipo                                  ,NIL }  ,;
                    { "E1_XTPSAP"   ,cTpDcCAOA                              ,NIL }  ,;
                    { "E1_NATUREZ"  ,cNatureza                              ,NIL }  ,;
                    { "E1_CLIENTE"  ,cCliente                               ,NIL }  ,;
                    { "E1_LOJA"     ,cLoja                                  ,NIL }  ,; 
                    { "E1_EMISSAO"  ,dEmissao                               ,NIL }  ,; 
                    { "E1_VENCTO"   ,dVencto                                ,NIL }  ,; 
                    { "E1_VENCREA"  ,dVencReal                              ,NIL }  ,; 
                    { "E1_VALOR"    ,nValor                                 ,NIL }  ,;
                    { "E1_HIST "    ,cHistorico                             ,NIL }  ,;
                    { "E1_MOEDA"    ,nMoeda                                 ,NIL }  ,;
                    { "E1_TXMOEDA"  ,nTaxaMoeda                             ,NIL }  ,;
                    { "E1_XREFER"   ,cReferencia                            ,NIL }  ,;
                    { "E1_XOBSJUT"  ,cObservacao                            ,NIL }  ,;
                    { "E1_ORIGEM"   ,"F01218RP"                             ,NIL }   ;
                }   

    aTitulo := FwVetByDic(aTitulo, 'SE1')

    MsExecAuto( { |x,y| FINA040(x,y)} , aTitulo, 3)

    If lMsErroAuto

        aAdd( aRet   ,.F.   )
        aAdd( aRet   ,""    )

        RollbackSX8()

        aLogErro    := GetAutoGRLog()

        For nAux := 1 To Len(aLogErro)
            cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
        Next

        fErase(NomeAutoLog())
        
        cHelpMsg    := cMsgLog
        cHelpSol    := ""
        cHelpTipo   := "Erro"

    Else 

        aAdd( aRet   ,.T.   )
        aAdd( aRet   ,SE1->E1_NUM  )

        If FindFunction("U_F0121603")
            U_F0121603("A", "4", { {"P55_MOEDA", oModel:GetValue("MODEL_P56", "P56_E1MOED")} })
        EndIf

        cHelpMsg    := "Repatriamento incluido!"
        cHelpSol    := "PO: " + cNumPO + CRLF+CRLF+"Prefixo: "+ cPrefixo + " | Título: " + cTitulo
        cHelpTipo   := "Sucesso"

    EndIf 

    oModel:SetErrorMessage("",,oModel:GetId(),,,cHelpMsg,cHelpSol)

    FWRestArea(aArea)
    FWRestArea(aAreaSE1)

Return( aRet )
/*/{Protheus.doc} AltP56
    Titulo de alteracao de Repatriamento de Pedido

    Sera gravado apenas o campo na alteracao:  
    P56_E1VENC	- Data de vencimento do Titulo a Receber

    Define a operacao que sera realizada na rotina. 
    3: Inclusao
    4: Alteracao
    5: Exclusao
    	
@author Gisele Morais   
@since  25/09/2026          
/*/
Static Function AltP56()
    Local aArea             := FWGetArea()
    Local aAreaSE1          := SE1->( FWGetArea() )
    Local oModel            := FWModelActive()
    Local lRet              := .T.
    Local aTitulo           := {}
    Local cFilSE1           := FwxFilial("SE1")
    Local cPrefixo          := P56->P56_E1PREF
    Local cTitulo           := P56->P56_E1NUM 
    Local cParcela          := P56->P56_E1PARC
    Local cTipo             := P56->P56_E1TIPO   
    Local aLogErro          := {}
	Local nAux              := 0 
	Local cMsgLog           := ""
    Local dVencto           := oModel:GetValue('MODEL_P56','P56_E1VENC')
    Local dVencRea          := oModel:GetValue('MODEL_P56','P56_E1VREA')
    Local cNauturez         := oModel:GetValue('MODEL_P56','P56_E1NATU')
    Local cAuxObs           := DtoC(dDataBase)+" - "+Left(Time(),5)+" - "+RetCodUsr()+" - ALTERAÇÃO: " + CRLF 
    Local cObservacao       := cAuxObs + oModel:GetValue('MODEL_P56','P56_OBSINC') 
    Local aRet              := {}
    Local cHelpMsg          := ""
    Local cHelpSol          := ""
    Local cHelpTipo         := "Atenção"
    
    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T. 
   
    If SE1->(msSeek(cFilSE1 + cPrefixo + cTitulo + cParcela + cTipo))

        If SE1->E1_VALOR = SE1->E1_SALDO 
         
            aTitulo := {    { "E1_FILIAL"   ,cFilSE1        , NIL }      ,;
                            { "E1_PREFIXO"  ,cPrefixo       , NIL }      ,;
                            { "E1_NUM"      ,cTitulo        , NIL }      ,;
                            { "E1_PARCELA"  ,cParcela       , NIL }      ,;
                            { "E1_TIPO"     ,cTipo          , NIL }      ,;
                            { "E1_XOBSJUT"  ,cObservacao    , NIL }      ,;
                            { "E1_VENCTO"   ,dVencto        , NIL }      ,;
                            { "E1_VENCREA"  ,dVencRea       , NIL }      ,;
                            { "E1_NATUREZ"  ,cNauturez      , NIL }       ;
                        }

            aTitulo := FwVetByDic(aTitulo, 'SE1')

            MsExecAuto( { |x,y| FINA040(x,y)} , aTitulo, 4)

            If lMsErroAuto

                lRet := .F.
                aLogErro := GetAutoGRLog()
                For nAux := 1 To Len(aLogErro)
                    cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
                Next
                fErase(NomeAutoLog())

                cHelpMsg := cMsgLog
                cHelpSol := ""
                cHelpTipo:= "Erro"               

                aAdd( aRet  ,.F.    )
                aAdd( aRet  ,""     )

            Else

                aAdd( aRet  ,.T.            )
                aAdd( aRet  ,SE1->E1_NUM    )

                If FindFunction("U_F0121603")
                    U_F0121603("G", "4", {})
                EndIf

                cHelpMsg := "Repatriamento alterado!"
                cHelpSol := "PO: " + P56->P56_PO_NUM + CRLF+CRLF+ "Prefixo: "+ cPrefixo + " | Título: " + cTitulo
                cHelpTipo:= "Sucesso"         
              
            EndIf 
        Else 

            aAdd( aRet  ,.F.    )
            aAdd( aRet  ,""     )

            cHelpMsg := "Títulos já baixados não podem ser alterados."
            cHelpSol := "Selecione outro título."
            
        EndIf

    Else
        
        aAdd( aRet  ,.F.    )
        aAdd( aRet  ,""     )

        cHelpMsg := "Título não localizado no módulo Financeiro"
        cHelpSol := "Entre em contato com administrador Protheus"
        
    Endif

    oModel:SetErrorMessage("",,oModel:GetId(),,,cHelpMsg,cHelpSol)

    FWRestArea(aArea)
    FWRestArea(aAreaSE1)
 
Return(aRet)
/*/{Protheus.doc} ExcP56
    Titulo de exclusao de Repatriamento de Pedido

    Define a operacao que sera realizada na rotina. 
    3: Inclusao
    4: Alteracao
    5: Exclusao
    
@author Gisele Morais   
@since  25/09/2026          
/*/
Static Function ExcP56()
    Local aArea             := FWGetArea()
    Local aAreaSE1          := SE1->( FWGetArea() )
    Local lRet              := .T.
    Local aTitulo           := {}
    Local cFilP56           := FwxFilial("SE1")
    Local cPrefixo          := P56->P56_E1PREF
    Local cTitulo           := P56->P56_E1NUM
    Local cParcela          := P56->P56_E1PARC
    Local cTipo             := P56->P56_E1TIPO
    Local aLogErro          := {}
	Local nAux              := 0 
	Local cMsgLog           := ""
    Local cHelpMsg          := ""
    Local cHelpSol          := ""
    Local cHelpTipo         := "Atenção" 
    Local oModel            := FWModelActive()
    
    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T.     
   
    If SE1->(msSeek(cFilP56 + cPrefixo + cTitulo + cParcela + cTipo))

        If SE1->E1_VALOR = SE1->E1_SALDO  
       
            //Exclusao de titulo no contas a receber 
            aTitulo := {    { "E1_FILIAL"   ,cFilP56       ,NIL     }     ,;
                            { "E1_PREFIXO"  ,cPrefixo      ,NIL     }     ,;
                            { "E1_NUM"      ,cTitulo       ,NIL     }     ,;
                            { "E1_PARCELA"  ,cParcela      ,NIL     }     ,;
                            { "E1_TIPO"     ,cTipo         ,NIL     }     ;
                       }

            MsExecAuto( { |x,y| FINA040(x,y)} ,aTitulo  ,5 )  

            If lMsErroAuto

                lRet        := .F.
                aLogErro    := GetAutoGRLog()

                For nAux := 1 To Len(aLogErro)
                    cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
                Next

                fErase(NomeAutoLog())

                cHelpMsg    := cMsgLog
                cHelpSol    := ""
                cHelpTipo   := "Erro"

            Else 

                If FindFunction("U_F0121603")
                    U_F0121603("B", "4", {})
                EndIf

                cHelpMsg    := "Repatriamento excluído!"
                cHelpSol    := "PO: " + P56->P56_PO_NUM + CRLF+CRLF+ "Prefixo: "+ cPrefixo + " | Título: " + cTitulo
                cHelpTipo   := "Sucesso"

            EndIf
        Else 

            aAdd( aRet  ,.F.    )
            aAdd( aRet  ,""     )

            cHelpMsg    := "Títulos já baixados não podem ser alterados."
            cHelpSol    := "Selecione outro título."
                
        EndIf

    Else
        
        cHelpMsg    := "Título não localizado no módulo Financeiro" 
        cHelpSol    := "Entre em contato com administrador Protheus" 
    
    Endif

    oModel:SetErrorMessage("",,oModel:GetId(),,,cHelpMsg,cHelpSol)
  
    FWRestArea( aArea       )   
    FWRestArea( aAreaSE1    )

Return(lRet)
/*/{Protheus.doc} F01218PO
    Valida Pedido de Importação SE esta bloqueado
    

@author Gisele Morais   
@since  14/10/2026          
/*/
User Function F01218PO( cNumPO  as character )
    Local cQuery            := ""
    Local cAliasSW2         := ""
    Local lRet              := .F.
    Local cHelpMsg          := ""
    Local cHelpSol          := "" 
    Local oModel            := FWModelActive()

    cQuery += " SELECT                                              "
    cQuery += "     SW2.W2_CONAPRO                                  "

    cQuery += " FROM " + RetSqlName("SW2") + " SW2                  " 

    cQuery += " WHERE
    cQuery += "     SW2.W2_FILIAL   = '" + FWxFilial("SW2") + "'    "
    cQuery += " AND SW2.W2_PO_NUM      = '" + cNumPO        + "'    "   
    cQuery += " AND SW2.D_E_L_E_T_  = ' '                           "
    
    cAliasSW2 := MPSysOpenQuery(ChangeQuery(cQuery))
    If (cAliasSW2)->( EoF() )
        
        cHelpMsg := "PO: " + ALLTRIM(cNumPO) + " não localizado!"

        cHelpSol := "Verifique o número do PO informado" + CRLF +;
                    "Entre em contato com o setor de Importação"

    Else
        
        If (cAliasSW2)->W2_CONAPRO == 'L' .or. (cAliasSW2)->W2_CONAPRO == '1' .or. Empty( (cAliasSW2)->W2_CONAPRO ) 

            lRet    := .T.

        Else
        
            cHelpMsg := "PO: " + ALLTRIM(cNumPO) + " esta pendente de aprovação!"
            cHelpSol := "Entre em contato com o setor de Importação"

        EndIf

    Endif

    (cAliasSW2)->( dbCloseArea() )

    if !lRet

        oModel:SetErrorMessage("",,oModel:GetId(),,,cHelpMsg,cHelpSol)

    Endif
    
Return( lRet )

/*/{Protheus.doc} MoedaPO
    Retorna a Moeda da PO selecionada da SW2

@author Gisele Morais   
@since  20/10/2026          
/*/
Static Function MoedaPO(cNumPO)
    Local cQuery            := ""
    Local cAliasSW2         := ""
    Local cRetMoeda         := ""   

    cQuery += " SELECT                                              "
    cQuery += "     SW2.W2_MOEDA                                    "

    cQuery += " FROM " + RetSqlName("SW2") + " SW2                  " 

    cQuery += " WHERE
    cQuery += "     SW2.W2_FILIAL   = '" + FWxFilial("SW2") + "'    "
    cQuery += " AND SW2.W2_PO_NUM   = '" + cNumPO           + "'    "   
    cQuery += " AND SW2.D_E_L_E_T_  = ' '                           "
    
    cAliasSW2 := MPSysOpenQuery(ChangeQuery(cQuery))

    If !(cAliasSW2)->( EoF() )

        cRetMoeda := (cAliasSW2)->W2_MOEDA

    Else
        
        cRetMoeda := "R$"

    Endif

    (cAliasSW2)->( dbCloseArea() )

Return( cRetMoeda )

/*/{Protheus.doc} F01218LIQ
    Funcao de processamento de Liquidacao de Repatriamento de Pedido
    Execução via MENUDEF

@author Gisele Morais   
@since  30/09/2026          
/*/
User Function F01218LIQ() 
    Local aArea             := FWGetArea()
    Local aAreaSE1          := SE1->( FWGetArea() )
    Local aBaixa            := {}
    Local cFilSE1           := FwxFilial("SE1")
    Local cPrefixo          := P56->P56_E1PREF  
    Local cTitulo           := P56->P56_E1NUM   
    Local cParcela          := P56->P56_E1PARC  
    Local cTipo             := P56->P56_E1TIPO
    Local cHistorico        := "REPALQ|PO:" + AllTrim(P56->P56_PO_NUM) + " |US:" + RetCodUsr() 
    Local cAuxObs           := CRLF + DtoC(dDataBase)+" - "+Left(Time(),5)+" - "+RetCodUsr()+" - LIQUIDAÇÃO: "
    Local aLogErro          := {}
	Local nAux              := 0 
	Local cMsgLog           := ""  
    Local aRet              := {}   
    Local cHelpMsg          := ""
    Local cHelpSol          := ""
    Local cHelpTipo         := "Atenção"
    Local n_MV              := 0
    Local lRet              := .F.

    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T. 

    //Limpa MV_PAR01 a MV_PAR20 
    For n_MV := 1 to 20
        cMV := "MV_PAR" + StrZero( n_MV ,2  ,0)
        (cMV)   := Space(50)
    Next
    //---

    If Empty( P56->P56_E1BAIX )

        //Janela de perguntas para preenchimento dos campos de Liquidacao do titulo a receber
        aRet := PergLiq()

        //Baixa de Título a Receber
        If aRet[1]
            
            If SE1->(msSeek(cFilSE1 + cPrefixo + cTitulo + cParcela + cTipo))    

                cE1Observacao := SE1->E1_XOBSJUT + cAuxObs + P56->P56_OBSLIQ         

                aBaixa := {     {"E1_FILIAL"    ,cFilSE1            ,Nil        }   ,;
                                {"E1_PREFIXO"   ,cPrefixo           ,Nil        }   ,;
                                {"E1_NUM"       ,cTitulo            ,Nil        }   ,;
                                {"E1_PARCELA"   ,cParcela           ,Nil        }   ,;   
                                {"E1_TIPO"      ,cTipo              ,Nil        }   ,;  
                                {"E1_ORIGEM"    ,"F01218RP"         ,Nil        }   ,; 
                                {"E1_XOBSJUT"   ,aRet[14]           ,NIL        }   ,;
                                {"AUTMOTBX"     ,aRet[7]            ,Nil        }   ,; 
                                {"AUTBANCO"     ,aRet[3]            ,Nil        }   ,;
                                {"AUTAGENCIA"   ,aRet[4]            ,Nil        }   ,;
                                {"AUTCONTA"     ,aRet[5]            ,Nil        }   ,;
                                {"AUTDTBAIXA"   ,aRet[11]           ,Nil        }   ,;    
                                {"AUTDTCREDITO" ,aRet[11]           ,Nil        }   ,;
                                {"AUTHIST"      ,cHistorico         ,Nil        }   ,;
                                {"AUTJUROS"     ,0                  ,Nil    ,.T.}   ,;
                                {"AUTTXMOEDA"   ,aRet[13]           ,Nil        }    ;
                            }

                aBaixa := FwVetByDic(aBaixa, 'SE1')
                FwMsgRun(,{ || MSExecAuto( {|x,y| Fina070(x,y) } ,aBaixa ,3) }, "Aguarde","Liquidação do Repatriamento de Pedido")
                        
                If lMsErroAuto
            
                    aLogErro := GetAutoGRLog()

                    For nAux := 1 To Len(aLogErro)
                        cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
                    Next

                    fErase(NomeAutoLog())
            
                    cHelpMsg    := cMsgLog
                    cHelpSol    := ""
                    cHelpTipo   := "Erro"

                Else 

                    RecLock("P56", .F.)
                        P56->P56_CONTRA := aRet[2]
                        P56->P56_E1BANC := aRet[3]
                        P56->P56_E1AGEN := aRet[4]
                        P56->P56_E1CONT := aRet[5]
                        P56->P56_E1XREF := aRet[6]
                        P56->P56_MOTBAI := aRet[7]
                        P56->P56_E1TAXA := aRet[13]
                        P56->P56_OBSLIQ := aRet[14]
                        P56->P56_BXHIST := cHistorico
                        P56->P56_E1BAIX := aRet[11]
                        P56->P56_USUBAI := RetCodUsr()                         
                    P56->(MsUnLock())

                    If FindFunction("U_F0121603")
                        U_F0121603("C", "4", {})
                    EndIf
                    
                    cHelpMsg    := "Liquidação de repatriamento realizada com sucesso!" 
                    cHelpSol    := "PO: " + P56->P56_PO_NUM + CRLF + CRLF + "Prefixo: " + cPrefixo + " | Título: " + cTitulo 
                    cHelpTipo   := "Sucesso"

                    Aviso( cHelpTipo  ,cHelpSol  ,{"OK"}   ,3 ,cHelpMsg ,,"BR_AZUL" )
                    lRet        := .T.

                Endif
            Else
                
                cHelpMsg    := "Título não localizado no módulo Financeiro" + CRLF + "Entre em contato com administrador Protheus"
                cHelpSol    := "PO: " + P56->P56_PO_NUM + CRLF+CRLF+ "Prefixo: "+ P56->P56_E1PREF + " | Título: " + P56->P56_E1NUM

            EndIf

        Else
        
            cHelpMsg    := "Liquidação de repatriamento abortada pelo usuário"
            cHelpSol    := ""

        EndIf   

    Else
        
        cHelpMsg := "Somente processos de Repatriamento de Pedidos com Status 'Em Aberto', podem ser liquidados"
        cHelpSol := "PO: " + P56->P56_PO_NUM + CRLF+CRLF+ "Prefixo: "+ P56->P56_E1PREF + " | Título: " + P56->P56_E1NUM

    Endif

    If !lRet
        
        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                cHelpTipo   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cHelpMsg    ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cHelpSol} 	 ;      //Array simples com mensagem de solução para o Help
            )
            
    Endif

    FWRestArea( aArea       )
    FWRestArea( aAreaSE1    )
 
Return( Nil )
/*/{Protheus.doc} PergLiq
			Monta parambox perguntas Liquidacao

@type       EndPoint
@author     TOTVS
@since      06/12/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function PergLiq()
	Local aParParamBox 	    := {}
	Local aRetParamBox 	    := {}
    Local lOpcao            := .F. 
    Local nTaxaBx           := ""
    Local aRet              := {}
  
    Private lTaxaBx         := .T.
    Private cMovBco         := ""

    if P56->P56_E1MOED == "R$ "
        lTaxaBx         := .F.
        nTaxaBx         := 1
    Else
        lTaxaBx         := .T.
        nTaxaBx         := 0 
    Endif

    //1
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Contrato" 											            ,;//	[2]-Descricao
							Space( GetSX3Cache( "P56_CONTRA"    ,"X3_TAMANHO"   )  )        ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_CONTRA"           ,"X3_PICTURE" )             ,;//	[4]-String contendo a Picture do campo
							"" 														        ,;//	[5]-String contendo a validacao
							""   												            ,;//	[6]-Consulta F3
							"" 														        ,;//	[7]-String contendo a validacao When
							80                                           		            ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //2
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Banco"										                    ,;//	[2]-Descricao
							Space( GetSX3Cache( "P56_E1BANC"	,"X3_TAMANHO"   )   )       ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_E1BANC"		    ,"X3_PICTURE" )             ,;//	[4]-String contendo a Picture do campo
							"U_F01218Bc(MV_PAR02) .or. Vazio()"                             ,;//	[5]-String contendo a validacao 
							"SA6"													        ,;//	[6]-Consulta F3
							"" 														        ,;//	[7]-String contendo a validacao When
							30 		                                                        ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //3
	AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Agência" 											            ,;//	[2]-Descricao
							Space( GetSX3Cache( "P56_E1AGEN"	,"X3_TAMANHO" ) )           ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_E1AGEN"		    ,"X3_PICTURE" )		        ,;//	[4]-String contendo a Picture do campo
							"U_F01218Ag(MV_PAR02, MV_PAR03) .or. Vazio()"                    ,;//	[5]-String contendo a validacao
							""  					    							        ,;//	[6]-Consulta F3
							"" 														        ,;//	[7]-String contendo a validacao When
							40 		                                                        ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //4
	AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Conta" 											            ,;//	[2]-Descricao
							Space( GetSX3Cache( "P56_E1CONT"	,"X3_TAMANHO" ) )           ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_E1CONT"		    ,"X3_PICTURE" )	            ,;//	[4]-String contendo a Picture do campo
							"U_F01218Ct(MV_PAR02, MV_PAR03, MV_PAR04) .or. Vazio()"         ,;//	[5]-String contendo a validacao
							""   												            ,;//	[6]-Consulta F3
							"" 														        ,;//	[7]-String contendo a validacao When
							60 		                                                         ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //5
	AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Referência"										            ,;//	[2]-Descricao
							Alltrim(P56->P56_E1XREF)                                         ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_E1XREF"		    ,"X3_PICTURE" ) 	        ,;//	[4]-String contendo a Picture do campo
							"" 														        ,;//	[5]-String contendo a validacao
							"" 														        ,;//	[6]-Consulta F3
							".F."   												        ,;//	[7]-String contendo a validacao When
							100 		                                                    ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //6
	AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Motivo Baixa" 											        ,;//	[2]-Descricao
							Space( GetSX3Cache( "P56_MOTBAI"    ,"X3_TAMANHO" ) )           ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_MOTBAI"		    ,"X3_PICTURE" )			    ,;//	[4]-String contendo a Picture do campo
							"U_F01218Mt() .or. Vazio()"                                     ,;//	[5]-String contendo a validacao
							"F7G"   												        ,;//	[6]-Consulta F3
							"" 														        ,;//	[7]-String contendo a validacao When
							40  		                                                    ,;//	[8]-Tamanho do MsGet
							.T. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //7
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Desc. Motivo" 											        ,;//	[2]-Descricao
							Space( GetSX3Cache( "F7G_DESCRI"    ,"X3_TAMANHO" ) )           ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "F7G_DESCRI"		    ,"X3_PICTURE" )			    ,;//	[4]-String contendo a Picture do campo
							""					                                            ,;//	[5]-String contendo a validacao
							""        												        ,;//	[6]-Consulta F3
							".F."   												        ,;//	[7]-String contendo a validacao When
							100  		                                                    ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
        )

    //8
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"PO"         											        ,;//	[2]-Descricao
							Alltrim(P56->P56_PO_NUM)                                        ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_PO_NUM"		    ,"X3_PICTURE" )		        ,;//	[4]-String contendo a Picture do campo
							""                             	                                ,;//	[5]-String contendo a validacao
							""        												        ,;//	[6]-Consulta F3
							".F."  												            ,;//	[7]-String contendo a validacao When
							100  		                                                    ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
        )

    //9
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Valor"      											        ,;//	[2]-Descricao
							P56->P56_E1VALO                                                 ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache("P56_E1VALO"            ,"X3_PICTURE")		        ,;//	[4]-String contendo a Picture do campo
							""                                                              ,;//	[5]-String contendo a validacao
							""        												        ,;//	[6]-Consulta F3
							".F."      												        ,;//	[7]-String contendo a validacao When
							100  		                                                    ,;//	[8]-Tamanho do MsGet
							.F. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
	    )

    //10
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Data da Baixa"      										    ,;//	[2]-Descricao
							dDataBase                                                       ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache("P56_E1BAIX"            ,"X3_PICTURE")  	        ,;//	[4]-String contendo a Picture do campo
							"U_F01218Bx(MV_PAR10)"                                          ,;//	[5]-String contendo a validacao
							""        												        ,;//	[6]-Consulta F3
							""      												        ,;//	[7]-String contendo a validacao When
							70                                                              ,;//	[8]-Tamanho do MsGet
							.T. 													         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
	    )

    //11
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Moeda" 											            ,;//	[2]-Descricao
							P56->P56_E1MOED                                                 ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56->P56_E1MOED"		,"X3_PICTURE" )			    ,;//	[4]-String contendo a Picture do campo
												                                            ,;//	[5]-String contendo a validacao
							   												                ,;//	[6]-Consulta F3
							".F."				      	                                    ,;//	[7]-String contendo a validacao When
							40  		                                                    ,;//	[8]-Tamanho do MsGet
							.F. 												             ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)        

    //12
    AADD( aParParamBox 	,{	1														        ,;// 	[1]-Tipo 1 -> MsGet()
							"Taxa Contratada"										        ,;//	[2]-Descricao
							nTaxaBx                                                         ,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "P56_E1TAXA"		,"X3_PICTURE" )			        ,;//	[4]-String contendo a Picture do campo
												                                            ,;//	[5]-String contendo a validacao
							   												                ,;//	[6]-Consulta F3
							"lTaxaBx"				      	                                ,;//	[7]-String contendo a validacao When
							70 		                                                        ,;//	[8]-Tamanho do MsGet
							lTaxaBx 												         ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															         ;
		)

    //13
	AADD( aParParamBox ,{   11                                                              ,; //   Tipo 11 -> MultiGet (Memo)                                                   
                            "Observações"                                                   ,; //   [2] = Descrição
                            ""                                                              ,; //   [3] = Inicializador padrão
                            ".T."                                                           ,; //   [4] = Validação
                            ".T."                                                           ,; //   [5] = When
                            .F.                                                              ; //   [6] = Campo com preenchimento obrigatório .T.=Sim .F.=Não (incluir a validação na função ParamOk)
                        }                                                                    ;
        )



	if  ParamBox(	aParParamBox													        ,;//01 - < aParametros > - Vetor com as configurações																								
					"Liquidação Repatriamento" 										        ,;//02 - < cTitle >      - Título da janela																								
					@aRetParamBox													        ,;//03 - < aRet >        - Vetor passador por referencia que contém o retorno dos parâmetros																								
				    { || U_VldTd() }              											,;//04 - < bOk >         - Code block para validar o botão Ok																								
																					        ,;//05 - < aButtons >    - Vetor com mais botões além dos botões de Ok e Cancel																								
					.T.																        ,;//06 - < lCentered >   - Centralizar a janela																								
																					        ,;//07 - < nPosX >       - Se não centralizar janela coordenada X para início																								
																					        ,;//08 - < nPosY >       - Se não centralizar janela coordenada Y para início																								
																					        ,;//09 - < oDlgWizard >  - Utiliza o objeto da janela ativa																								
																					        ,;//10 - < cLoad >       - Nome do perfil se caso for carregar																								
					.F.																        ,;//11 - < lCanSave >    - Salvar os dados informados nos parâmetros por perfil																								
					.F.	 															         ;//12 - < lUserSave >   - Configuração por usuário																								
				)

        lOpcao := MsgYesNo("Confirma Liquidação deste Repatriamento?", "Atenção")

        aAdd( aRet      ,lOpcao     )   //                  1
        aAdd( aRet      ,MV_PAR01   )   //Contrato          2
        aAdd( aRet      ,MV_PAR02   )   //Banco             3
        aAdd( aRet      ,MV_PAR03   )   //Agencia           4
        aAdd( aRet      ,MV_PAR04   )   //Conta             5
        aAdd( aRet      ,MV_PAR05   )   //Referência        6
        aAdd( aRet      ,MV_PAR06   )   //Motivo da baixa   7
        aAdd( aRet      ,MV_PAR07   )   //Desc. da baixa    8
        aAdd( aRet      ,MV_PAR08   )   //PO                9
        aAdd( aRet      ,MV_PAR09   )   //Valor             10          
        aAdd( aRet      ,MV_PAR10   )   //Data da Baixa     11    
        aAdd( aRet      ,MV_PAR11   )   //Moeda             12
        aAdd( aRet      ,MV_PAR12   )   //Taxa da baixa     13
        aAdd( aRet      ,MV_PAR13   )   //Observações       14
    Else
        aAdd( aRet      ,.F.        )
    Endif

Return( aRet )
/*/{Protheus.doc} F01218ELI
    Funcao de processamento de Estorno de Liquidacao de Repatriamento de Pedido

@author Gisele Morais   
@since  30/09/2026          
/*/
User Function F01218ELI()
    Local lRet          := .T.
    Local aSays         := {}
    Local aButtons      := {}
    Local lOk           := .F.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"
    Local lAbort        := .F.
   
    If !Empty(P56->P56_E1BAIX) .and. Empty(P56->P56_DATCOM)
    
        //Popula as linhas que serão mostradas na tela
        aAdd(aSays, "Esta ação tem como objetivo realizar o Estorno da Baixa")
        aAdd(aSays, "Título - " + P56->P56_E1NUM + "| Prefixo - " + P56->P56_E1PREF + "| Parcela - " + P56->P56_E1PARC + "| Tipo - " + P56->P56_E1TIPO )
        aAdd(aSays, "Data da Baixa - " + DtoC( P56->P56_E1BAIX) )
        aAdd(aSays, "Moeda - " + P56->P56_E1MOED + "| Valor - " + Transform( P56->P56_E1VALO    ,GetSX3Cache("P56_E1VALO"   ,"X3_PICTURE") ) )

        //Botões da tela, cada botão tem um Bloco de Código
        aAdd(aButtons, { 1, .T., {|| lOk := .T., FechaBatch() }} )
        aAdd(aButtons, { 2, .T., {|| lOk := .F., FechaBatch() }} )

        //Chama a tela principal
        FormBatch("Estornar Baixa Repatriamento", aSays, aButtons)

        //Se foi confirmado a tela
        If lOk
            FwMsgRun(,{ || lRet := ESTLIQSE1( @cHelpMsg ,@cHelpSol ) }, "Aguarde","Estorno de Liquidação de Repatriamento de Pedido")

            if lRet
                
                cHelpMsg    := "Estorno de liquidação do Repatriamento de Pedido realizada com sucesso!"

                cHelpSol    :=  "PO: "      + P56->P56_PO_NUM                                       + CRLF  + CRLF +; 
                                "Prefixo: " + P56->P56_E1PREF   + "| Título: " + P56->P56_E1NUM

                cHelpTipo   := "Sucesso"

                Aviso( cHelpTipo  ,cHelpSol  ,{"OK"}   ,3 ,cHelpMsg ,,"BR_AZUL" )

            Else
                cHelpTipo   := "Falha"
            Endif

        Else

            lRet        := .F.
            lAbort      := .T.
            cHelpMsg    := "Estorno da Liquidação de repatriamento abortada pelo usuário"
            cHelpSol    := ""

             Aviso( cHelpTipo  ,cHelpSol  ,{"OK"}   ,3 ,cHelpMsg ,,"BR_AZUL" )       
                
        Endif

    Else
        
        lRet        := .F.
        cHelpMsg    :=  "Não é possível executar esta ação para o status atual deste Repatriamento de Pedido "   +CRLF   +CRLF   +;
                        "Somente processos de Repatriamento de Pedidos com Status 'Liquidado', podem ser estornados"
        cHelpSol    := ""
            
    Endif

    If !lRet .and. !lAbort

        Help(   NIL                         ,;      //Mantido por compatibilidade, não utilizar
                NIL                         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"                   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL                         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                " " + CRLF + cHelpMsg       ,;      //Mensagem apresentada pelo help quando o código não é informado
                1                           ,;      //Linha inicial para apresentar a mensagem
                0                           ,;      //Coluna inicial para apresentar a mensagem
                NIL                         ,;      //Mantido por compatibilidade, não utilizar
                NIL                         ,;      //Mantido por compatibilidade, não utilizar
                NIL                         ,;      //Mantido por compatibilidade, não utilizar
                NIL                         ,;      //Mantido por compatibilidade, não utilizar
                .f.                         ,;      //Indica se deve gravar log da mensagem de Help
                {" " + CRLF + cHelpSol} 	 ;      //Array simples com mensagem de solução para o Help
            )

    Endif

Return( lRet )
/*/{Protheus.doc} ESTLIQSE1
        Estorno de Liquidacao de Repatriamento de Pedido

        Define a operacao que sera realizada na rotina. 
        3: Baixa de titulo
        5: Cancelamento de baixa
        6: Exclusao de baixa

@author Gisele Morais   
@since  22/09/2026          
/*/
Static Function ESTLIQSE1(  cHelpMsg    as character    ,;
                            cHelpSol    as character     ;
                         )
    Local aArea             := FWGetArea()
    Local lRet              := .T.
    Local aBaixa            := {}
    Local cFilP56           := FwxFilial("SE1")
    Local cPrefixo          := P56->P56_E1PREF  
    Local cTitulo           := P56->P56_E1NUM   
    Local cParcela          := P56->P56_E1PARC      
    Local cTipo             := P56->P56_E1TIPO
    Local nValor            := P56->P56_E1VALO
    Local aLogErro          := {}
	Local nAux              := 0 
	Local cMsgLog           := ""
    Local cBanco            := P56->P56_E1BANC
    Local cAgencia          := P56->P56_E1AGEN
    Local cConta            := P56->P56_E1CONT
    Local cMotBx            := P56->P56_MOTBAI
    
    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T. 

    If SE1->(msSeek(cFilP56 + cPrefixo + cTitulo + cParcela + cTipo)) 

        // Cancelamento da baixa do titulo a receber
        aBaixa := {     {"E1_FILIAL"   ,cFilP56             ,Nil            }   ,;
                        {"E1_PREFIXO"  ,cPrefixo            ,Nil            }   ,;
                        {"E1_NUM"      ,cTitulo             ,Nil            }   ,;
                        {"E1_PARCELA"  ,cParcela            ,Nil            }   ,;   
                        {"E1_TIPO"     ,cTipo               ,Nil            }   ,;     
                        {"E1_VALOR"    ,nValor              ,Nil            }   ,;
                        {"E1_ORIGEM"   ,"F01218RP"          ,Nil            }   ,;
                        {"AUTMOTBX"    ,cMotBx              ,Nil            }   ,; 
                        {"AUTBANCO"    ,cBanco              ,Nil            }   ,;
                        {"AUTAGENCIA"  ,cAgencia            ,Nil            }   ,;
                        {"AUTCONTA"    ,cConta              ,Nil            }   ,;
                        {"AUTDTBAIXA"  ,dDataBase           ,Nil            }   ,;
                        {"AUTDTCREDITO",dDataBase           ,Nil            }   ,;
                        {"AUTJUROS"    ,0                   ,Nil    ,.T.    }   ,;
                        {"AUTVALREC"   ,nValor              ,Nil            }    ;
                    }

        MSExecAuto( {|x,y| Fina070(x,y)} ,aBaixa ,5 )
        
        If lMsErroAuto

            lRet        := .F.
            aLogErro    := GetAutoGRLog()

            For nAux := 1 To Len(aLogErro)
                cMsgLog += Alltrim(aLogErro[nAux]) + CRLF
            Next

            fErase(NomeAutoLog())

            cHelpMsg    := cMsgLog
            cHelpSol    := ""
        
        Else 

            RecLock("P56", .F.)
                P56->P56_DATELQ := dDataBase
                P56->P56_USUELQ := RetCodUsr()   
                P56->P56_CONTRA := ""
                P56->P56_E1BANC := ""
                P56->P56_E1AGEN := ""
                P56->P56_E1CONT := ""
                P56->P56_E1XREF := ""
                P56->P56_MOTBAI := ""
                P56->P56_E1TAXA := 0
                P56->P56_BXHIST := ""
                P56->P56_E1BAIX := CtoD( Space(8) )
                P56->P56_USUBAI := "" 
                P56->P56_OBSLIQ := ""
            P56->( msUnLock() )

            If FindFunction("U_F0121603")
                U_F0121603("D", "4", {})
            EndIf

        EndIf
    EndIf

    FWRestArea(aArea)

Return(lRet)
/*/{Protheus.doc} QRYBANCO
    Query para pesquisa de Banco, Agencia e Conta Corrente

@author Gisele Morais   
@since  30/09/2026        
/*/
Static Function QRYBANCO(   cBanco      as character    ,;
                            cAgencia    as character    ,;
                            cConta      as character     ;
                        )
    Local cQuery  := ""

	cQuery := " SELECT                                          " 
    cQuery += "         A6_COD, A6_AGENCIA, A6_NUMCON           "
	cQuery += "    FROM " + RetSqlName("SA6") + " SA6           "
	cQuery += " WHERE A6_FILIAL = '" + xFilial("SA6") + "'      "

    If !Empty(cBanco)
	    cQuery += "    AND RTRIM(A6_COD)= '" + AllTrim(cBanco) + "' "
	EndIf

    If !Empty(cAgencia)
        cQuery += "    AND RTRIM(A6_AGENCIA) = '" + AllTrim(cAgencia) + "' "
	EndIf

    If !Empty(cConta)
        cQuery += "    AND RTRIM(A6_NUMCON) = '" + AllTrim(cConta) + "' "
	EndIf

    cQuery += "    AND SA6.D_E_L_E_T_ <> '*' "

Return( cQuery )
/*/{Protheus.doc} F01218Bc
    Query para pesquisa de Banco

@author Gisele Morais   
@since  30/09/2026        
/*/
User Function F01218Bc( cBanco  as character )
    Local cQuery        := QRYBANCO(cBanco)
    Local cAliasA6      := ""
    Local lRet          := .F.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"

    cAliasA6 := MPSysOpenQuery(ChangeQuery(cQuery))

    If (cAliasA6)->(!Eof())
        lRet    := .T.
    Else

        cHelpMsg    := "Banco não encontrado!"
        cHelpSol    := ""      

        Help(NIL,NIL,cHelpTipo,NIL,cHelpMsg,1,0,NIL,NIL,NIL,NIL,.F.,{cHelpSol}) 
    EndIf

    (cAliasA6)->( dbCloseArea() )

Return( lRet )
/*/{Protheus.doc} F01218Ag
    Query para pesquisa de Agencia

@author Gisele Morais   
@since  30/09/2026        
/*/
User Function F01218Ag( cBanco      as character    ,;
                        cAgencia    as character    ;
                      )
    Local cQuery        := QRYBANCO(cBanco, cAgencia)
    Local cAliasA6      := ""
    Local lRet          := .f.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"

    cAliasA6 := MPSysOpenQuery(ChangeQuery(cQuery))

    If (cAliasA6)->(!Eof())
        lRet        := .T.
    Else

        cHelpMsg    := "Agencia não encontrada!"
        cHelpSol    := ""

        Help(NIL,NIL,cHelpTipo,NIL,cHelpMsg,1,0,NIL,NIL,NIL,NIL,.F.,{cHelpSol}) 
    EndIf

    (cAliasA6)->( dbCloseArea() )

Return( lRet )
/*/{Protheus.doc} F01218Ct
    Query para pesquisa de Conta Corrente

@author Gisele Morais   
@since  30/09/2026        
/*/
User Function F01218Ct( cBanco      as character    ,;
                        cAgencia    as character    ,;
                        cConta      as character     ;
                      )
    Local cQuery        := QRYBANCO(cBanco, cAgencia, cConta)
    Local cAliasA6      := ""
    Local lRet          := .F.
    Local cHelpMsg      := ""
    Local cHelpSol      := ""
    Local cHelpTipo     := "Atenção"

    cAliasA6 := MPSysOpenQuery(ChangeQuery(cQuery))

    If (cAliasA6)->(!Eof())
        lRet    := .T.
    Else

        cHelpMsg    := "Conta não encontrada!"
        cHelpSol    := ""
        
        Help(NIL,NIL,cHelpTipo,NIL,cHelpMsg,1,0,NIL,NIL,NIL,NIL,.F.,{cHelpSol})  
    EndIf

    (cAliasA6)->( dbCloseArea() )

Return(lRet)
/*/{Protheus.doc} F01218Bx
    Valida data da baixa na liquidação (Validação conforme produto padrão)

@author Gisele Morais   
@since  30/09/2026        
/*/
User Function F01218Bx( dDtBaixa    as date )
    Local lRet              as logical
    Local cMsgErr           as character
    Local cMsgSol           as character

    lRet                    := .T.

    If ( dDtBaixa < P56->P56_E1EMIS .OR. dDtBaixa > dDataBase)
        lRet                := .F.   
        
        cMsgErr             :=  " "                                                                                                                             + CRLF  +; 
                                "A Data da Baixa " + DtoC( dDtBaixa )   + " não pode ser maior que a data base do sistema " + DtoC(dDataBase )          + CRLF  + CRLF  +;
                                "A Data da Baixa " + DtoC( dDtBaixa )   + " não pode ser menor que a data de emissão      " + DtoC(P56->P56_E1EMIS )    + CRLF 
                             
        cMsgSol             :=  "Informe uma data válida"

        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
            )     

    Endif

Return(lRet)
/*/{Protheus.doc} F01218AN
    Anexar Documento (chamado 001010, 25/11/2026, Joni): banco de conhecimento do
    Protheus para o lançamento posicionado (MsDocument da P56, manutenção).

@author Joni
@since  25/11/2026
/*/
User Function F01218AN()
    Local aArea         := FWGetArea()

    Private cCadastro   := "Repatriamento de Pedido"

    If !P56->(Eof())
        MsDocument("P56", P56->(RecNo()), 4)
    EndIf

    FWRestArea(aArea)

Return Nil
/*/{Protheus.doc} F01218LEG
    Legenda

@author Gisele Morais   
@since  30/09/2026        
/*/
User Function F01218LEG()
    Local aLegenda := {}
    Local cTitulo  := "Repatriamento de Pedido"

    aAdd( aLegenda, { "BR_VERDE",   "Repatriamento em Aberto" })
    aAdd( aLegenda, { "BR_AZUL",    "Repatriamento Liquidado" })
    aAdd( aLegenda, { "BR_PRETO",   "Repatriamento Compensado" })
     
    BrwLegenda( cTitulo, "Legenda", aLegenda )

Return
/*/{Protheus.doc} F01218Mt
    Valida Motivo da baixa

@author Gisele Morais   
@since  22/09/2026          
/*/
User Function F01218Mt()   
    Local lRet          as logical
    Local aAreaAtu      as array
    Local aAreaF7G      as array
    Local cMotBx        as character
    Local cMsgErr       as character           
    Local cMsgSol       as character   

    lRet                := .F.

    if !Empty( MV_PAR06 )

        aAreaAtu            := FWGetArea()
        aAreaF7G            := F7G->( FWGetArea() ) 
        cMotBx              := PadR( MV_PAR06   ,GetSX3Cache("F7G_SIGLA"    ,"X3_TAMANHO") )

        F7G->( dbSetOrder(1) ) //F7G_FILIAL+F7G_SIGLA
        
        if F7G->( msSeek( FWxFilial("F7G") + cMotBx ) ) 

            lRet        := .T.
            MV_PAR07    := F7G->F7G_DESCRI
            cMovBco     := F7G->F7G_MOVBCO

        Else

            cMsgErr     :=  " "                                                                         + CRLF +;                        
                            "Motivo da Baixa : " + Alltrim(MV_PAR06) + " Não localizada!"

            cMsgSol     :=  " "                                                                         + CRLF +;
                        "Informe um Motivo de Baixa válido"

            Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                    NIL         ,;      //Mantido por compatibilidade, não utilizar
                    "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                    NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                    cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                    1           ,;      //Linha inicial para apresentar a mensagem
                    0           ,;      //Coluna inicial para apresentar a mensagem
                    NIL         ,;      //Mantido por compatibilidade, não utilizar
                    NIL         ,;      //Mantido por compatibilidade, não utilizar
                    NIL         ,;      //Mantido por compatibilidade, não utilizar
                    NIL         ,;      //Mantido por compatibilidade, não utilizar
                    .f.         ,;      //Indica se deve gravar log da mensagem de Help
                    {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
                )

        Endif
        
        FWRestArea( aAreaAtu )
        FWRestArea( aAreaF7G )

    Endif

Return( lRet )
/*/{Protheus.doc} VldTd
    Validação Tudo OK do Parambox de Liquidação

@author Gisele Morais   
@since  22/09/2026          
/*/
User Function VldTd()
    Local lRet      as logical
    Local cMsgErr   as character
    Local cMsgSol   as character
    Local cAuxMsg   as character

    lRet            := .T.
    cMsgErr         := ""
    cMsgSol         := ""
    cAuxMsg         := ""

    if Empty( MV_PAR06 )
    
        lRet        := .F.

        cMsgErr     :=  " "                                                                         + CRLF +;
                        "Existem campo(s) obrigatório(s) não informado(s)"                  + CRLF  + CRLF +;
                        "Motivo da Baixa não informado"


        cMsgSol     :=  " "                                                                         + CRLF +;
                        "Informe um Motivo de Baixa Válido"                    

    Endif

    if lRet .and. cMovBco  == "S" 

        if Empty( MV_PAR02 )
            cAuxMsg += "Banco"      + CRLF
        Endif

        if Empty( MV_PAR03 )
            cAuxMsg += "Agência"    + CRLF
        Endif

        if Empty( MV_PAR04 )
            cAuxMsg += "Conta"
        Endif

        if !Empty(cAuxMsg)

            lRet    := .F.

            cMsgErr :=  " "                                                                         + CRLF +;
                        "Existem campo(s) obrigatório(s) não informado(s)"                  + CRLF  + CRLF +;
                        "Motivo da Baixa :" + Alltrim(MV_PAR06) + "-" + Alltrim(MV_PAR07)           + CRLF +;
                        "Obrigatório preencher o(s) campo(s) "                              + CRLF  + CRLF +;
                        cAuxMsg

            cMsgSol :=  " "                                                                         + CRLF +;
                        "Motivo da Baixa infomado realiza movimentação bancária"                    + CRLF +;
                        "Informe os dados bancários"

        Endif
        
    Endif

    if !lRet

        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
            )
    Endif

Return( lRet )
