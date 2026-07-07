#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#Include 'FWMVCDEF.CH'
#INCLUDE "DBINFO.CH"
#INCLUDE "FWBROWSE.CH"
#Include "Colors.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
#INCLUDE "SHELL.CH"

#define CRLF chr(13) + chr(10)  

Static _oMark		As Object
Static _oDlgMark	As Object
Static _oCheckCli	As Object
Static _oCheckTra	As Object
Static _oCheckAll	As Object
Static _oCheckPDF	As Object
Static _oCheckXML	As Object
Static _oPanelUp	As Object
Static _oTela		As Object
Static _oPanelDown	As Object

Static _dDataIni	:= CtoD(Space(08))
Static _dDataFim 	:= Date()
Static _nTamArqCSV	:= 100
Static _cNotaDe	 	:= Space(TamSx3("F2_DOC")[1]) //Space(Len(SF2->F2_DOC)) //Space(TamSx3("F2_DOC")[1]) 
Static _cNotaAte 	:= Space(TamSx3("F2_DOC")[1]) //Space(Len(SF2->F2_DOC)) //Space(TamSx3("F2_DOC")[1]) 
Static _cCodCli  	:= Space(TamSx3("F2_CLIENTE")[1]) //Space(Len(SF2->F2_CLIENTE)) //Space(TamSx3("F2_CLIENTE")[1]) 
Static cCodCli		:= Space(TamSx3("F2_CLIENTE")[1]) //Space(Len(SF2->F2_CLIENTE)) //Space(TamSx3("F2_CLIENTE")[1])
Static _cCNPJCli 	:= Space(TamSx3("A1_CGC")[1]) //Space(Len(SA1->A1_CGC)) //Space(TamSx3("A1_CGC")[1]) 
Static nSaldo		:= 0
Static cNomeCli		:= Space(TamSx3("ZB0_NOMCLI")[1]) //Space(Len(ZB0->ZB0_NOMCLI)) //Space(TamSx3("ZB0_NOMCLI")[1])
Static nTotalSel	:= Space(TamSx3("F2_VALBRUT")[1]) //Space(Len(SF2->F2_VALTOT)) //Space(TamSx3("F2_VALTOT")[1])
Static lLimite		:= .F. // Variável para controlar se o limite de seleção de notas foi atingido ou não | .T. = Atingido, .F. = Não atingido
Static cFiltro		:= ""

/*/{Protheus.doc} ZFATF038
    Monitor de Notas Fiscais - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF038()

Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character

Static cTitulo := "Monitor de Notas Fiscais - Floor Plan"
Static oBrowse := Nil

// popular tabela ZB1 com as notas
Begin Sequence

	If !(FwxFilial("ZB1") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	DbSelectarea("ZB1")
	ZB1->(DbSetOrder(1))

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias("ZB1")
    oBrowse:SetDescription(cTitulo)
	//oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
    oBrowse:ForceQuitButton()    

	// CRIAR LEGENDA PARA O CAMPO ZB1_STATUS COM STATUS DE "TRANSMITIDOS" OU "NÃO TRANSMITIDOS" PARA O FLOOR PLAN
	oBrowse:AddLegend( "ZB1->ZB1_STATUS == '0' "	, "BR_CINZA"	, OemToAnsi("NF Não Enviada ao SAFRA")	)  
	oBrowse:AddLegend( "ZB1->ZB1_STATUS == '3' "	, "BR_AZUL"		, OemToAnsi("NF Enviada ao SAFRA")		)  
	oBrowse:AddLegend( "ZB1->ZB1_STATUS == '2' "	, "DISABLE"		, OemToAnsi("NF Recusada pelo SAFRA")  	)  
	oBrowse:AddLegend( "ZB1->ZB1_STATUS == '1' "	, "ENABLE"		, OemToAnsi("NF Aprovada pelo SAFRA")  	)  
 
	oBrowse:AddButton("Montar Lote"  			  , { || FwMsgRun(,{ | _oSay | U_ZFATF039()/*U_SelNotas( ZB1->ZB1_GRPMON )*/ } , "Buscando Notas Fiscais", "Aguarde..." )  			  } ,,,, .F., 2 )
	oBrowse:AddButton("Processar Retorno Faturamento" , { || FwMsgRun(,{ | _oSay | U_ZFATF033( /*@_oSay*/ ) 	 } , "Processando Retorno de Faturamento", "Aguarde..."	) } ,,,, .F., 2 )

	oBrowse:Refresh(.F.)
    oBrowse:Activate()

End Sequence

Return

/*/{Protheus.doc} SelNotas
	Busca NFs a serem selecionadas
	@type  User Function
	@author Victor Gisoldi Matos
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
User Function SelNotas(/*cCodCli*/)

Local _cIdCab		:= ""
Local _cIdGrid		:= ""
Local _oGroup		:= Nil
Local _oFnt10    	:= TFont():New("Courier New",10,0)
Local _aAdvSize		:= {}
Local _aInfoAdvSize	:= {}
Local _aObjSize		:= {}
Local _aObjCoords	:= {}
Local _aArea 		:= GetArea()
Local _aColumns		:= {}
Local _aCampos		:= {}
//Local aCliente 		:= {}
Local cSaldoDisp	:= ""

Static cGrpEconomico	:= Space(TamSx3("ZB0_GRPMON")[1]) //Local cGrpEconomico	:= cCodCli
Static aSeleciodados	:= {}

// Resetar variáveis de controle
lLimite		:= .F.
nTotalSel	:= Space(TamSx3("F2_VALBRUT")[1])
cCondPgto 	:= AllTrim(SuperGetMV("CMV_FAT029",,"005")) //criar variavel para condicao de pagamento especifica // CRIAR PARAMETRO CONDICAO DE PAGAMENTO F2_COND "005" cCondPgto
cFiltro		:= ""
_dDataIni	:= CtoD(Space(08))
_dDataFim 	:= Date()
_cNotaDe 	:= Space(TamSx3("F2_DOC")[1])
_cNotaAte 	:= Space(TamSx3("F2_DOC")[1])

//aCliente	:= BuscaClientes(cGrpEconomico) // Busca os clientes relacionados ao grupo econômico informado
//nSaldo 		:= BuscaSaldo(cGrpEconomico) // Busca o saldo disponível para o grupo econômico informado
cSaldoDisp	:= Transform(nSaldo, "@E 999,999,999.99")

DbSelectArea("SF2")

_aAdvSize		:= MsAdvSize( )
_aInfoAdvSize	:= { _aAdvSize[1] , _aAdvSize[2] , _aAdvSize[3] , _aAdvSize[4] , 5 , 15 }
aAdd( _aObjCoords , { 000 , 000 , .T. , .T. } )
_aObjSize		:= MsObjSize( _aInfoAdvSize , _aObjCoords )
	
Define MsDialog _oDlgMark From _aAdvSize[7],0 to _aAdvSize[6],_aAdvSize[5] Title "Seleção de Notas Fiscais a Transmitir" Pixel  

// Cria o conteiner onde serao colocados os paineis
_oTela     	:= FWFormContainer():New( _oDlgMark )
_cIdCab	  	:= _oTela:CreateHorizontalBox( 25 )
_cIdGrid   	:= _oTela:CreateHorizontalBox( 70 )

_oTela:Activate( _oDlgMark, .F. )

//Cria os paineis onde serao colocados os browses
_oPanelUp  	:= _oTela:GeTPanel( _cIdCab )
_oPanelDown	:= _oTela:GeTPanel( _cIdGrid )
 	
_nLinha 	:= _aObjSize[1,2]
_nCol   	:= 70
_nLinha2 	:= _aObjSize[1,4]
@ 0 , _nLinha	GROUP _oGroup TO _nCol,_nLinha2  LABEL OemToAnsi("Parametros Pesquisa") OF _oPanelUp PIXEL	
	
_nLinha := _aObjSize[1,1]*0.2
_nCol   := _aObjSize[1,2] + 10  

@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Emissão De") SIZE 038,007 		OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+1 	MSGET _dDataIni SIZE 040,007	OF _oPanelUp 		PIXEL WHEN .T. VALID .T.
@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Emissão Até") SIZE 038,007 			OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+80	MSGET _dDataFim SIZE 040,007	OF _oPanelUp  		PIXEL WHEN .T. VALID !Empty(_dDataFim) .And. _dDataFim >= _dDataIni
@ _nLinha	, _nCol+160 SAY   OemToAnsi("Nota Fiscal De") SIZE 038,007 		OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+160 MSGET _cNotaDe SIZE 010,007		OF _oPanelUp F3 'SF2' PIXEL WHEN .T. VALID .T.
@ _nLinha	, _nCol+240 SAY   OemToAnsi("Nota Fiscal Até") SIZE 038,007 	OF _oPanelUp PIXEL
@ _nLinha+6	, _nCol+240	MSGET _cNotaAte SIZE 010,007	OF _oPanelUp F3 'SF2' PIXEL WHEN .T. VALID .T.

_nLinha += 20
@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Grupo Economico") SIZE 045,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+1	MSGET cGrpEconomico SIZE 060,007	OF _oPanelUp F3 'ZB0'	PIXEL WHEN .T. VALID .T.
@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Nome Grupo") SIZE 045,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+80	MSGET cNomeCli SIZE 060,007	OF _oPanelUp	PIXEL WHEN .F. VALID .T.
@ _nLinha	, _nCol+160 SAY   OemToAnsi("Saldo Disponível") SIZE 045,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+160	MSGET cSaldoDisp SIZE 060,007	OF _oPanelUp	PIXEL WHEN .F. VALID .T.
@ _nLinha	, _nCol+240 SAY   OemToAnsi("Total Selecionado") SIZE 045,007 	OF _oPanelUp PIXEL
@ _nLinha+6 , _nCol+240	MSGET nTotalSel SIZE 060,007	OF _oPanelUp	PIXEL WHEN .F. VALID .T.

//Preparar visualização de colunas   
_aColumns := {}
_aCampos  := {}

Aadd(_aCampos,{"F2_DOC"     , PesqPict("SF2","F2_DOC")}  ) 
Aadd(_aCampos,{"F2_SERIE"   , PesqPict("SF2","F2_SERIE")} )  
Aadd(_aCampos,{"F2_CLIENTE" , PesqPict("SF2","F2_CLIENTE")} )  
Aadd(_aCampos,{"F2_LOJA"    , PesqPict("SF2","F2_LOJA")} )  
Aadd(_aCampos,{"F2_EMISSAO" , PesqPict("SF2","F2_EMISSAO")} )  
Aadd(_aCampos,{"F2_EST"     , PesqPict("SF2","F2_EST")} )  
aEval(_aCampos, { |e| Aadd(_aColumns, { Posicione('SX3', 2, AllTrim(e[1]), 'X3Titulo()'), e[1], SX3->X3_TIPO, SX3->X3_TAMANHO, SX3->X3_DECIMAL,e[2]} ) } )

_oMark := FWMarkBrowse():New()
_oMark:SetAlias( "SF2" )
_oMark:SetFields(_aColumns)
_oMark:SetFontBrowse(_oFnt10) 
_oMark:SetDescription("Selecionar Notas ")  

// Filtra somente notas autorizadas na SEFAZ
cFiltro  +=  " F2_FILIAL = '"+xFilial('SF2')+"' AND F2_FIMP = 'S' "
//cCodCli := ArrTokStr(aCliente, ",") // Transformar array de clientes em string para filtro
If !Empty(cCodCli)
	cFiltro += " AND F2_CLIENTE IN (" + cCodCli + ") " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
EndIf
If !Empty(cCondPgto)
	cFiltro += " AND F2_COND = " + cCondPgto + " " // FILTRO POR CONDIÇÃO DE PAGAMENTO
EndIf
_oMark:SetFilterDefault("@"+cFiltro)

//Indica o container onde sera criado o browse
_oMark:SetOwner(_oPanelDown)
//Indicador do campo que sofrerá o checklist
_oMark:SetFieldMark( 'F2_OK' ) // CRIAR CAMPO PARA MARK 
//Cria botão sair caso não esteja previsto  
_oMark:ForceQuitButton()                  
_oMark:SetMenuDef( 'ZFATF038' )

// CRIAR LEGENDA PARA O CAMPO F2_XFLOORP COM STATUS DE "TRANSMITIDOS" OU "NÃO TRANSMITIDOS" PARA O FLOOR PLAN
_oMark:AddLegend( "F2_XFLOORP == ' '"	, "BR_CINZA"	, OemToAnsi("NF Não Enviada ao SAFRA"		)	)  
_oMark:AddLegend( "F2_XFLOORP == 'X'"	, "DISABLE"		, OemToAnsi("NF Enviada ao SAFRA"			)	)  
_oMark:AddLegend( "F2_XFLOORP == 'S'"	, "BR_AZUL"		, OemToAnsi("NF Na fila de Envio ao SAFRA"	)	)  
//_oMark:AddLegend( "F2_XFLOORP == 'A'"	, "ENABLE"		, OemToAnsi("NF Aprovada pelo SAFRA"		)  	)  

_oMark:AddButton( "Envia NFs Selecionadas" , { || FwMsgRun(,{ | _oSay | If(EnviaArquivos( @_oSay), _oDlgMark:End(),_oMark:Refresh(.F.)) } , "Processando Arquivo " , "Aguarde...")  },,,, .F., 2 )  
_oMark:AddButton( "Aplicar Filtro" 		 , { || FwMsgRun(,{ | _oSay | AtuFiltro( @_oSay), _oMark:Refresh(.F.) } 						, "Processando Arquivo " , "Aguarde...")  },,,, .F., 2 )  

_oMark:SetAfterMark( { || AtualizaTotal( @nTotalSel ) } )

_oMark:DisableReport()
_oMark:SetInvert(.F.)
_oMark:Activate()

ACTIVATE MSDIALOG _oDlgMark CENTERED

RestArea(_aArea)

Return Nil

/*/{Protheus.doc} AtuFiltro
	Atualiza o MarkBrowse conforme filtro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtuFiltro(_oSay)

Local _cFiltro := cFiltro
Local aCliente := {}

aCliente	:= BuscaClientes(cGrpEconomico) // Busca os clientes relacionados ao grupo econômico informado

cCodCli := ArrTokStr(aCliente, ",") // Transformar array de clientes em string para filtro

_cCodCli := cCodCli

DbSelectArea("SF2")

If ! Empty(_cNotaAte)

	_cFiltro  +=  "	AND F2_DOC BETWEEN '" + _cNotaDe + "' AND '" + _cNotaAte + "' "+ CRLF 

Endif

If !Empty(_dDataFim)

	_cFiltro  +=  "	AND F2_EMISSAO BETWEEN '" + DtoS(_dDataIni) + "' AND   '"+DtoS(_dDataFim)+"' "+ CRLF 

Endif

If !Empty(_cCodCli)

	_cFiltro  +=  "	AND F2_CLIENTE IN (" + _cCodCli + ") "+ CRLF

EndIf

If !Empty(_cFiltro)

	_oMark:SetFilterDefault("@"+_cFiltro)
    _oMark:Refresh(.F.)

Endif	

Return _cFiltro

/*/{Protheus.doc} ValidCli
	Efetua a validação do código do cliente informado no parâmetro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ValidCli(_cCod, _cCnpj)

Local _lRet 	:= .T.
Local _cChave	:= ""

If ValType(_cCod) == "C" .And. !Empty(_cCod)

	SA1->(DbSetOrder(1))
	_cChave := XFilial("SA1")+_cCod //+_cLoja		

ElseIf ValType(_cCnpj) == "C"  .And. !Empty(_cCnpj)

	SA1->(DbSetOrder(3))
	_cChave := XFilial("SA1")+_cCnpj		

Endif

If !Empty(_cChave)

	_lRet := SA1->(DbSeek(_cChave))

	If !_lRet

		MsgInfo("Cliente Não localizado !", "Atenção")

	Endif 

Endif	

Return _lRet 

/*/{Protheus.doc} EnviaArquivos
	Envia para o Floor Plan os arquivos selecionados (chama da função ZFATF035())
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function EnviaArquivos( _oSay) 

Local _cMark    := _oMark:Mark()
Local _cAlias 	:= GetNextAlias()
Local _lRet 	:= .F.
Local lReenvia	:= .F.
Local _nRegSelect
//Local aLinha	:= {}
Local aNota		:= {} // Array para armazenar as notas selecionadas para envio ao Floor Plan
Local aLote		:= {} // Array para armazenar o lote de notas selecionadas para envio ao Floor Plan

Begin Sequence

	// ANALISA O LIMITE DE CREDITO DOS CLIENTES SELECIONADOS PARA ENVIO
	If lLimite // F= Limite não atingido, T= Limite atingido

		MsgAlert("Limite de Crédito atingido, arquivos não serão enviados!", "Atenção")
		Break

	EndIf

    //Define o nome do alias temporário
	BeginSql Alias _cAlias  
        %NoParser%
       	SELECT SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_OK 		= %Exp:_cMark%
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If (_cAlias)->(Eof()) .Or. (_cAlias)->NREGSF2 == 0

		Break

    Endif

	(_cAlias)->(DbGotop())

	While (_cAlias)->(!Eof())

		SF2->(DbGoto((_cAlias)->NREGSF2))

		If SF2->F2_XFLOORP	== 'X' // Verifica se a nota já foi enviada para o Floor Plan, caso tenha sido enviada, não soma o valor da nota para o total selecionado

			lReenvia := .T.

		EndIf

		(_cAlias)->(DbSkip()) 

    EndDo

	If lReenvia

		If !MsgYesNo("Atenção, existem notas selecionadas que já foram enviadas para o Floor Plan, deseja enviar novamente?", "Atenção")
					
			MsgInfo("Envio de arquivos cancelado!", "Atenção")
			_lRet := .F.
			Break

		EndIf
	
	EndIf

	(_cAlias)->(DbGotop())
	Count To _nRegSelect	
	(_cAlias)->(DbGotop())

	// JOGA NUM ARRAY OS CLIENTES E SEUS RESPECTIVOS SOMATORIOS DE VALOR DAS NOTAS PARA ANALISE DE LIMITE DE CREDITO
    While (_cAlias)->(!Eof())

		SF2->(DbGoto((_cAlias)->NREGSF2))

		aNota	:= {}

        If SF2->F2_OK == _cMark

			_oSay:SetText("Processando nota fiscal: "+SF2->F2_DOC)
			ProcessMessage()

			// ADICIONA AS INFORMAÇÕES DAS NOTAS SELECIONADAS EM UM ARRAY PARA ENVIAR PARA A FUNCAO DE ENVIO DOS ARQUIVOS PARA O FLOOR PLAN | ZFATF035
			aAdd( aNota , { "DOCUMENTO"	, SF2->F2_DOC   	} ) // [n][1][1]
            aAdd( aNota , { "SERIE"		, SF2->F2_SERIE		} ) // [n][1][2]
			aAdd( aNota , { "CLIENTE"	, SF2->F2_CLIENTE	} ) // [n][1][3]
			aAdd( aNota , { "LOJA"		, SF2->F2_LOJA		} ) // [n][1][4]
			aAdd( aNota , { "EMISSAO"	, SF2->F2_EMISSAO	} ) // [n][1][5]
			aAdd( aNota , { "VALOR"		, SF2->F2_VALBRUT	} ) // [n][1][6]
			aAdd( aNota , { "CHAVE"		, SF2->F2_CHVNFE	} ) // [n][1][7]

			AAdd( aLote , aNota ) // Junta as notas em um unico lote

        Endif 

		(_cAlias)->(DbSkip()) 

    EndDo

    // CHAMA A FUNÇÃO DE ENVIO DOS ARQUIVOS PARA O FLOOR PLAN, PASSANDO O ARRAY DE NOTAS SELECIONADAS
	_lRet := U_ZFATF035(aLote) // Função que gera e envia

	If _lRet

		If RecLock( "SF2", .F. )

			SF2->F2_OK 		:= ' ' 
			SF2->F2_XFLOORP := 'X' // Marca a nota como enviada para o Floor Plan

			SF2->(MsUnLock())

		EndIf

		If !lReenvia // Se não for reenvio, atualiza o saldo disponível para o cliente subtraindo o valor das notas enviadas
					
			AtualizaSaldo( SF2->F2_VALBRUT )	// Atualiza o saldo disponível para o cliente após o envio das notas selecionadas

		EndIf

	Else
				
		//MsgAlert("Erro ao processar a Nota Fiscal: " + SF2->F2_DOC + "-" + SF2->F2_SERIE + " ! Este arquivo não será gerado, tente novamente mais tarde!" ,"Atenção")

	EndIf

End Sequence 

_oMark:Refresh(.F.)

If Select(_cAlias) <> 0

	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())

Endif  

Return _lRet

/*/{Protheus.doc} AtualizaTotal
	Atualiza o "Total Selecionado" conforme o usuário marcar ou desmarca as notas para envio
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtualizaTotal( nTotalSel )

Local _cMark	:= _oMark:Mark()
Local nSoma 	:= 0
Local _cAlias	:= GetNextAlias()

Begin Sequence
 
    //Define o nome do alias temporário
	BeginSql Alias _cAlias  
        %NoParser%
       	SELECT SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_OK 		= %Exp:_cMark%
			AND SF2.F2_XFLOORP 	<> 'X' // Não soma o valor das notas que já foram enviadas para o Floor Plan
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If (_cAlias)->(Eof()) .Or. (_cAlias)->NREGSF2 == 0

		Break

    Endif

	(_cAlias)->(DbGotop())

	While (_cAlias)->(!Eof())

		SF2->(DbGoto((_cAlias)->NREGSF2))

	    If SF2->F2_OK == _cMark
	        nSoma += SF2->F2_VALBRUT
	    EndIf

	    (_cAlias)->(DbSkip()) 
	EndDo

	If nSoma > nSaldo

		MsgAlert("Atenção, o total selecionado para envio é maior que o saldo disponível para o cliente!", "Atenção")
		lLimite := .T. // Seta a variável de controle de limite como verdadeira para indicar que o limite foi atingido
		
	Else

		lLimite := .F. // Seta a variável de controle de limite como falsa para indicar que o limite não foi atingido

	EndIf

End Sequence 

nTotalSel := Transform(nSoma, "@E 999,999,999.99")

_oMark:Refresh()

If Select(_cAlias) <> 0

	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())

Endif  

Return

/*/{Protheus.doc} BuscaClientes
	Busca os códigos dos clientes relacionados ao grupo econômico informado
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BuscaClientes(cCodCli)

Local cAliasSA1		:= GetNextAlias()
Local cWhere		:= ""
Local aCliente 		:= {}
Local cGrpEconomico	:= cCodCli

Begin Sequence

	cWhere += " AND SA1.A1_CGC LIKE '" + cGrpEconomico + "%' " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasSA1  
		SELECT 
			SA1.A1_COD	AS CODSA1
			/*,SA1.A1_LOJA AS LOJASA1*/
		FROM %Table:SA1% SA1
		WHERE SA1.%notDel%
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			%Exp:cWhere%
		GROUP BY(SA1.A1_COD)	
	EndSQL

	If (cAliasSA1)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	While (cAliasSA1)->(!Eof())

		aadd(aCliente, "'" + (cAliasSA1)->CODSA1 + "'" ) // Preenche o array de Clientes com os códigos encontrados

		(cAliasSA1)->(DbSkip()) 

	EndDo

End Sequence

If Select(cAliasSA1) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasSA1)->(DbCloseArea())
	Ferase(cAliasSA1+GetDBExtension())

Endif 

Return aCliente

/*/{Protheus.doc} BuscaSaldo
	Busca o saldo disponível para o grupo econômico informado
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BuscaSaldo(cCodCli)

Local cAliasZB0		:= GetNextAlias()
Local cWhere		:= ""
Local cGrpEconomico	:= cCodCli

Begin Sequence

	cWhere := "" // Resetar variável de filtro para buscar o saldo do cliente
	cWhere += " AND ZB0.ZB0_GRPMON = '" + cGrpEconomico + "' " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasZB0  
		SELECT 
			ZB0.ZB0_NOMCLI	AS NOMCLIZB0,
			ZB0.ZB0_SALDO	AS SALDOZB0
		FROM %Table:ZB0% ZB0
		WHERE ZB0.%notDel%
			AND ZB0.ZB0_FILIAL 	= %xFilial:ZB0%
			%Exp:cWhere%
	EndSQL

	If (cAliasZB0)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	nSaldo 		:= (cAliasZB0)->SALDOZB0 // Preenche a variável de saldo disponível para o cliente
	cNomeCli	:= (cAliasZB0)->NOMCLIZB0 // Preenche a variável de nome do cliente para exibir no monitor

End Sequence

If Select(cAliasZB0) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasZB0)->(DbCloseArea())
	Ferase(cAliasZB0+GetDBExtension())

Endif 

Return nSaldo

/*/{Protheus.doc} AtualizaSaldo
	Atualiza o saldo disponível para o cliente após o envio das notas selecionadas
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 01/04/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtualizaSaldo( nValor )

Local cAliasZB0		:= GetNextAlias()
Local cWhere		:= ""
Local cGrpEconomico	:= cCodCli

Begin Sequence

	cWhere := "" // Resetar variável de filtro para buscar o saldo do cliente
	cWhere += " AND ZB0.ZB0_GRPMON = '" + cGrpEconomico + "' " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasZB0  
		SELECT 
			ZB0.R_E_C_N_O_    AS  NREGZB0
		FROM %Table:ZB0% ZB0
		WHERE ZB0.%notDel%
			AND ZB0.ZB0_FILIAL 	= %xFilial:ZB0%
			%Exp:cWhere%
		GROUP BY(ZB0.R_E_C_N_O_)
	EndSQL

	If (cAliasZB0)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	// Atualiza o saldo na tabela ZB0
	(cAliasZB0)->(DbGoTop())

	ZB0->(DbGoto((cAliasZB0)->NREGZB0)) // Busca o registro do grupo econômico na tabela ZB0

	nSaldo := ZB0->ZB0_SALDO - nValor // Atualiza a variável de saldo disponível para o cliente subtraindo o valor das notas enviadas

	If RecLock("ZB0",.F.)

		ZB0->ZB0_SALDO := nSaldo // Atualiza o campo de saldo com o novo valor
			
		ZB0->(MsUnLock())

	EndIf

End Sequence

_oMark:Refresh(.F.)

If Select(cAliasZB0) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasZB0)->(DbCloseArea())
	Ferase(cAliasZB0+GetDBExtension())

Endif 

Return 
