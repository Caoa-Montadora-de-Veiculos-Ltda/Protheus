#include "FWMBROWSE.CH"
#include "FWMVCDEF.CH"
#include "Totvs.ch"   
#include "Topconn.ch"
#include "ZPECF008.CH"

Static oZPEC08Peca  := DMS_Peca():New()
Static _oSaldoPec	:= SaldoCAOAPEC():New()  //GAP098 | Desmembrar itens bloqueados por invent?rio - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 08/11/2023

/*/{Protheus.doc} ZPECF008
Responsavel por Aglutinar e Separacao do orcamento passando pelas fases automaticamente
@type 	function
@author DAC-Denilso
@since 	01/11/2021
/*/
User Function ZPECF008()

	Local   bBlock        := ErrorBlock({|e| fErroBlock(e, .F.)}) as codeblock
	Local   nZ            := 0

	Private _cChave42     := "ZPECF042"
	Private _cChave08     := "ZPECF008"
	Private _cMarca       := ""
	Private _cMsgRollBack := "Rollback realizado devido a erro de execucao do processo de aglutinacao e separacao do orcamento ! "
	Private _aRollBack    := {}

	Begin Sequence
		
		ZPECF008A()

	End Sequence

	ErrorBlock(bBlock)

	For nZ := 1 To Len(_aRollBack)
		VS1->(DBGoTo(_aRollBack[nZ]))
		RecLock("VS1", .F.)
		VS1->VS1_OBSAGL := StrTran(VS1->VS1_OBSAGL, UPPER(_cMsgRollBack), "")
		VS1->(MsUnLock())
	Next

Return()

/*/{Protheus.doc} fErroBlock
Trata o erro caso ocorra liberando Lock e dando rollback
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 01/08/2026
@param oError, object, Objeto com os dados de erro
/*/
Static Function fErroBlock(oError , lQueda)

	Local   nZ     := 0  as numeric
	Local   cErro  := "" as character
	
	Default lQueda := .F.

	If oError:gencode > 0
		If InTransact()
			DisarmTransaction()
		EndIf

		DBUnlockAll()

		If Type("_cMarca") != "U" .and. !Empty(_cMarca)
			UnlockByName(_cChave08 + _cMarca + cFilAnt + "_lock" , .T., .T. )
		EndIf

		UnlockByName(_cChave08 + cFilAnt + "_lock" , .T., .T. )

		cErro := "Erro durante a execucao do processo de aglutinacao e separacao do orcamento ! " + CRLF + ;
				"Erro: " + cValToChar(oError:gencode) + CRLF + ;
				"Linha: " + cValToChar(oError:procline) + CRLF + ;
				"Descricao: " + oError:description + CRLF + ;
				"Pilha de execucao: " + oError:ERRORSTACK

		FWLogMsg(cErro,	"Atencao")

		//Reverte apenas os orcamentos ainda sem picking gerado (os ja enviados a RG LOG nao podem voltar)
		For nZ := 1 To Len(_aRollBack)
			VS1->(DBGoTo(_aRollBack[nZ]))
			RecLock("VS1", .F.)
			VS1->VS1_OBSAGL += cErro
			VS1->(MsUnLock())
		Next
	EndIf

	For nZ := 1 To Len(_aRollBack)
		VS1->(DBGoTo(_aRollBack[nZ]))
		RecLock("VS1", .F.)
		VS1->VS1_OBSAGL := StrTran(VS1->VS1_OBSAGL, UPPER(_cMsgRollBack), "")
		VS1->(MsUnLock())
	Next	
Return()

/*/{Protheus.doc} ZPECF008A
Responsavel por Aglutinar e Separacao do orcamento passando pelas fases automaticamente
@type 		function
@author 	DAC-Denilso
@since 		01/11/2021
@version 	V.03
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@menu       Nao Informado
@history    16/12/2022, DAC, PEC031 - Limite de Credito - Revitalizacao DAC
@    		19/05/2023, DAC, PEC042 - Controle de saldo e e-mail apos integracao de armazenagem - Imprimir sem passar pelo parametro chamada ZPECR007
			08/11/2023, DAC, GAP098 | Desmembrar itens bloqueados por inventario - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 
/*/
Static Function ZPECF008A()

	Local   _aSays	      := {}                                              as array
	Local   _aButtons	  := {}                                              as array
	Local   _cCadastro    := OemToAnsi(STR0001)                              as character //"Separacao orcamento"
	Local   _cTitle  	  := OemToAnsi(STR0002)                              as character //"Separacao orcamento"
	Local   _aPar    	  := {}                                              as array
	Local   _aRet    	  := {}                                              as array
	Local   _nRet		  := 0                                               as numeric
	Local   _lZPECF008    := SuperGetMV( "CMV_PEC009"  ,,.T. )               as logical   //Parametro de utilizacao do programa, Default Verdadeiro
	Local   _cArmazem     := AllTrim(SuperGetMV( "CMV_PEC050"  ,,"" ))       as character //Armazens de processamento da onda
	Local   _aArmazem 	  := StrToArray(_cArmazem,";")                       as array
	Local   _cCliFatDe	  := Space(TamSx3("VS1_CLIFAT")[1])                  as character
	Local   _cCliFatAte   := Space(TamSx3("VS1_CLIFAT")[1])                  as character
	Local   _cLojaCFDe 	  := Space(TamSx3("VS1_LOJA")[1])                    as character
	Local   _cLojaCFAte   := Space(TamSx3("VS1_LOJA")[1])                    as character
	Local   _dDataIni	  := CtoD(Space(08))                                 as date
	Local   _dDataFim	  := CtoD(Space(08))                                 as date
	Local   _cNumOrcDe	  := Space(TamSx3("VS1_NUMORC")[1])                  as character
	Local   _cNumOrcAte	  := Space(TamSx3("VS1_NUMORC")[1])                  as character
	Local   _cCodProd	  := Space(TamSx3("B1_COD")[1])                      as character
	Local   _cCodMarca	  := Space(TamSx3("VE1_CODMAR")[1])                  as character
	Local   _aVar		  := {}                                              as array
	Local   _aCampos	  := {}                                              as array
	Local   _cAliasPesq   := GetNextAlias()                                  as character
	Local   _aChave 	  := {}                                              as array
	Local   _lJob   	  := If( IsBlind(),.T.,.F.)                          as logical
	Local   _oSay		  := Nil                                             as object
	Local   _aOndaRel 	  := {}                                              as array
	Local   _lRet         := .F.                                             as logical
	Local   _cFilNNR      := ""                                              as character
	Local   nZ            := 0                                               as numeric

	Private _cAglutina 	  := ""
	Private _aMensAglu	  := {}
	Private _dDtaOnda     := dDataBase
	Private _cHoraOnda    := SubStr(Time(),1,5)
	Private cFilAnt		  := xFilial("VS1")
	Private _cErroOnda    := ""
	
	Public  _cProduto     := ""
	Public  _lBloqCredito := .F.
	Public  _lRollBack	  := .F.
	Public  _cClienteBC   := ""
	Public  _cOrcSaldoInc := ""
	Public  _cLogProc     := ""
	Public  aVS1Status    := {}
	Public  aOrcArm02     := {}

	If !_lZPECF008                             
		Return()
	Endif        

	LockByName(_cChave08 + cFilAnt + "_lock",.T.,.T.,.T.)

	If !LockByName(_cChave42 + cFilAnt + "_lock",.T.,.T.,.T.)
		MsgInfo("Nao e possivel realizar a Geracao da Onda." + Char(13)+Char(10) + ;
				" Manutencao do Tipos de Pedidos em Andamento. " + Char(13)+Char(10),;
				"Atencao")
		Return()
	Else
		UnlockByName( _cChave42 + cFilAnt + "_lock" , .T., .T. ,.T.) 			
	EndIf

	If Empty(_cArmazem)
		Help( , ,"Atencao",,"Nao informado parametro CMV_PEC050 de Armazem a ser avaliado na Onda !",4,1) //Atencao / 
		_lRet := .F.
		Return()
	Endif 

	If Len(_aArmazem) == 0
		Help( , ,"Atencao",,"Verificar parametro CMV_PEC050 de Armazem a ser avaliado na Onda, com problemas !",4,1) //Atencao / 
		_lRet := .F.
		Return()
	Endif

	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
		SELECT 	
			VX5.VX5_CHAVE,
			VX5.VX5_CODIGO,
			VX5.VX5_DESCRI
		FROM
			%Table:VX5% VX5 
		WHERE
				VX5.VX5_FILIAL 	=  %xFilial:VX5% 
			AND VX5.VX5_CHAVE 	IN ('Z00','Z01')
			AND VX5.%notDel%
		ORDER BY 
			VX5.VX5_CHAVE, 
			VX5.VX5_CODIGO	
	EndSql

	If (_cAliasPesq)->(Eof())  
		Help( , ,"Atencao",,"Nao foram encontrados Tipos de Pedidos e ou Tipos de Modal tabela VX5 !",4,1) //Atencao / Necessario informar os parametros 
		_lRet := .F.
		Return()
	Endif
	
	While (_cAliasPesq)->(!Eof())
		aAdd(_aChave, {;
						AllTrim((_cAliasPesq)->VX5_CHAVE), ;
						AllTrim((_cAliasPesq)->VX5_CODIGO),;
						AllTrim((_cAliasPesq)->VX5_DESCRI),;
						0                                 ,; //Posicao do Parametro selecionado
					};
		)
		(_cAliasPesq)->(DbSkip())
	End	

	aAdd(_aPar,{1,OemToAnsi(STR0007) ,_cCliFatDe			,"@!"		,".T."	,"SA1" 	,".T."	,50,.F.}) //Cod. Cliente de
	aAdd(_aPar,{1,OemToAnsi(STR0009) ,_cLojaCFDe			,"@!"		,".T."	, 		,".T."	,50,.F.}) //Loja Cliente de
	aAdd(_aPar,{1,OemToAnsi(STR0008) ,_cCliFatAte			,"@!"		,".T."	,"SA1" 	,".T."	,50,.T.}) //Cod. Cliente Ate
	aAdd(_aPar,{1,OemToAnsi(STR0010) ,_cLojaCFAte			,"@!"		,".T."	, 		,".T."	,50,.T.}) //Loja Cliente ate
	aAdd(_aPar,{1,OemToAnsi(STR0011) ,_dDataIni				,"@D"		,".T."	, 		,".T."	,50,.F.}) //Data Inicial orcamento
	aAdd(_aPar,{1,OemToAnsi(STR0012) ,_dDataFim				,"@D"		,".T."	, 		,".T."	,50,.T.}) //Data Final orcamento
	aAdd(_aPar,{1,OemToAnsi(STR0013) ,_cNumOrcDe			,"@!"		,".T."	, 		,".T."	,50,.F.}) //Numero orcamento de
	aAdd(_aPar,{1,OemToAnsi(STR0014) ,_cNumOrcAte			,"@!"		,".T."	, 		,".T."	,50,.T.}) //Numero orcamento Ate
	aAdd(_aPar,{1,OemToAnsi(STR0040) ,_cCodProd				,"@!"		,".T."	,"SB1" 	,".T."	,50,.F.}) //Codigo do Produto
	aAdd(_aPar,{1,OemToAnsi(STR0041) ,_cCodMarca			,"@!"		,".T."	,"VE1" 	,".T."	,50,.T.}) //Codigo do marca
	aAdd(_aPar,{3,OemToAnsi(STR0042) ,2 ,{STR0005,STR0006,STR0043}	,60,"",.F.})  //Descricao / 1=Sim 2=Nao 3=Todos

	For nZ := 1 To Len(_aChave)
		aAdd(_aPar,{3,OemToAnsi(_aChave[nZ,3]) ,2 ,{STR0005,STR0006}	,60,"",.F.})  //Descricao / 1=Sim 2=Nao
		_aChave[nZ,4] := Len(_aPar)
	Next

	aAdd(_aPar, {3, OemToAnsi(STR0039) ,2 ,{STR0005                                                                , STR0006}, 080, "", .F.})  //Todas Alternativas / 1=Sim 2=Nao
	aAdd(_aPar, {3, OemToAnsi(STR0044) ,2 ,{STR0005 + " (Se orcamento inicial nao preenchido e final com ZZZZZZZZ)", STR0006}, 175, "", .T.})  //BY PASS / 1=Sim 2=Nao

	// Monta Tela principal
	aAdd(_aSays, OemToAnsi(STR0020)                                                     ) //Este Programa tem  como  Objetivo  realizar a separacao de Produtos
	aAdd(_aSays, OemToAnsi(STR0030)                                                     ) //constantes  no orcamento, sendo aglutinado conforme  definicoes 
	aAdd(_aSays, OemToAnsi(STR0031)                                                     ) //previas e enviando a quantidade para a separacao dos orcamentos.
	aAdd(_aSays, OemToAnsi(STR0032)                                                     ) //Clique no botao Parametros para alterar as definicoes da rotina. 
	aAdd(_aSays, OemToAnsi(STR0033)                                                     ) //Depois clique no Botao OK.
	aAdd(_aSays, OemToAnsi("")                                                          ) //""
	aAdd(_aSays, OemToAnsi("ARMAZENS DE PROCESSAMENTO DA ONDA ==> "+ AllTrim(_cArmazem))) //Depois clique no Botao OK.

	aAdd(_aButtons, {1, .T., {|o| FechaBatch(), _nRet:=1										  }})
	aAdd(_aButtons, {2, .T., {|o| FechaBatch()													  }})
	aAdd(_aButtons, {5, .T., {|o| ParamBox(_aPar, _cTitle, @_aRet,,, .T.,,,, "ZPECF008", .T., .T.)}})

	FormBatch( _cCadastro, _aSays, _aButtons )

	If _nRet <> 1
		Return()
	Endif

	If Len(_aRet) == 0
		Help( , ,OemToAnsi(STR0028),,OemToAnsi(STR0027),4,1) //Atencao / Necessario informar os parametros 
		Return()
	Endif

	_cAglutina 	:= ""
	_aMensAglu	:= {}
	_dDtaOnda   := dDataBase
	_cHoraOnda	:= SubStr(Time(),1,5)
	_cMarca     := MV_PAR10//_cCodMarca
	_cProduto   := alltrim(_aRet[09])
	_cFilNNR    := FWXFilial("NNR")

	If LockByName(_cChave08 +_cMarca + cFilAnt + "_lock",.T.,.T.)
		For nZ := 1 To Len(_aArmazem)
			LockByName(_cChave08 + cFilAnt + "_lock", .T., .T., .T.)

			NNR->(DBSetOrder(1)) //NNR_FILIAL+NNR_CODIGO
			If NNR->(MsSeek(_cFilNNR+ _aArmazem[nZ]))
				If _lJob
					ZPECF08PRC( _aRet, _aVar, _aCampos, _aChave, _aArmazem[nZ], @_aOndaRel )
				Else
					FwMsgRun(,{ |_oSay| ZPECF08PRC( _aRet, _aVar, _aCampos, _aChave, _aArmazem[nZ], @_aOndaRel, @_oSay ) }, "Separacao orcamentos armazem "+_aArmazem[nZ]+" - "+AllTrim(NNR->NNR_DESCRI)+", Aguarde...")  //Separacao orcamentos / Aguarde
				Endif

				//Queda no processamento do armazem: transacao desfeita e mensagem gravada no VS1, nao processa os demais
				If !Empty(_cErroOnda)
					Exit
				EndIf
			Else
				_cLogProc += "Nao encontrado armazem " + _aArmazem[nZ] + " na tabela NNR !" + CRLF
			EndIf
		Next

		If !Empty(_cErroOnda) .And. !_lJob
			Help( , ,"Atencao",,"Processamento interrompido por erro. As alteracoes do armazem foram desfeitas e a mensagem foi gravada nos orcamentos (VS1_OBSAGL)." + CRLF + _cErroOnda,1,0)
		EndIf

		If Len(_aOndaRel) > 0
			ZPECF08RESumo(_aOndaRel)

			ZPECF08R07(_aOndaRel)

			fAtuLimC(_aOndaRel)
		EndIf
	Else
		MsgInfo("Nao e possivel realizar a Geracao da Onda." + CRLF + ;
				" Onda sendo Gerada para a Marca . " + _cMarca + CRLF+;
				" Outras Marcas Liberadas",;
				"Atencao")
	EndIf

	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif  

	DBUnlockAll()

	UnlockByName(_cChave08 +_cMarca + cFilAnt + "_lock" , .T., .T. ) 	
	UnlockByName(_cChave08 + cFilAnt + "_lock" , .T., .T. ) 
Return

Static Function fSZ1Alt(cCampo as character, xValor as variant)

	Local nLoc := 0 as numeric

	nLoc := aScan(_aVS1Alt, {|x| x[1] == cCampo})
	If nLoc > 0
		_aVS1Alt[nLoc,2] := xValor
	Else
		aAdd(_aVS1Alt, {cCampo, xValor})
	EndIf

Return

/*/{Protheus.doc} ZPECF008
Responsavel pelo processamento Aglutinando e Separando do orcamento passando pelas fases automaticamente
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@history    06/07/2022, DAC, Alterado select para onda incluido para nao trazer com picking preenchido ZK_XPICKI
/*/
Static Function ZPECF08PRC( _aRet, _aVar, _aCampos, _aChave , _cLocal, _aOndaRel, _oSay )
	
	Local   _cAliasTRB    	:= GetNextAlias()                                          as character
	Local   _cAliasTP       := GetNextAlias()                                          as character
	Local   _cCliFatDe 		:= _aRet[01]                                               as character
	Local   _cLojaCFDe		:= _aRet[02]                                               as character
	Local   _cCliFatAte 	:= _aRet[03]                                               as character
	Local   _cLojaCFAte 	:= _aRet[04]                                               as character
	Local   _dDataIni		:= _aRet[05]                                               as date
	Local   _dDataFim		:= _aRet[06]                                               as date
	Local   _cNumOrcDe 		:= _aRet[07]                                               as character
	Local   _cNumOrcAte 	:= _aRet[08]                                               as character
	Local   _cCodProd		:= _aRet[09]                                               as character
	Local   _cMarca			:= _aRet[10]                                               as character
	Local   _nXBO			:= _aRet[11]                                               as numeric
	Local   _nTodos			:= _aRet[Len(_aRet) -1]                                    as numeric
	Local   _nByPass		:= _aRet[Len(_aRet)]                                       as numeric
	Local   _cWhere			:= ""                                                      as character
	Local   _aWherePed		:= {}                                                      as array
	Local   _aWhereTra		:= {}                                                      as array
	Local   _aVS1			:= {}                                                      as array
	Local   _lRet			:= .T.                                                     as logical
	Local   _lSepara		:= .F.                                                     as logical
	Local   _lValCred  		:= .T.                                                     as logical
	Local   _cFaseConf 		:= Alltrim(GetNewPar("MV_MIL0095","4"))                    as character // Fase de Conferencia e Separacao
	Local   _cFaseOrc 		:= AllTrim(GetNewPar("MV_FASEORC","023R45F"))              as character
	Local   _cConectWis  	:= AllTrim(SuperGetMV( "CMV_PEC031"  ,,"WIS.V_ENDERECO_ESTOQUE@DBLINK_WISPROD")) as character
	Local   _cTPedTransf 	:= AllTrim(SuperGetMV( "CMV_PEC038" ,,"" ))                as character //tipo de pedido de transferencia
	Local   _nRegProcess	:= 0                                                       as numeric
	Local   _nProcessado	:= 0                                                       as numeric
	Local   _nGerado		:= 0                                                       as numeric
	Local   _nTotByPass		:= 0                                                       as numeric
	Local   _nLimAvalia		:= 0                                                       as numeric
	Local   _nEnviado 		:= 0                                                       as numeric
	Local   _nEnviadoErr 	:= 0                                                       as numeric
	Local   nI              := 0                                                       as numeric
	Local   _lInconSaldo	:= .F.                                                     as logical
	Local   _cStatus        := ""                                                      as character
	Local   _nPos           := 0                                                       as numeric
	Local   _cObs           := ""                                                      as character
	Local   _aBackOrder     := {}                                                      as array
	Local   _aSeqVS3        := {}                                                      as array
	Local   _aVS3Reg        := {}                                                      as array
	Local   _cTipoPed		:= ""                                                      as character
	Local   _cTipoModal	:= ""                                                      as character
	Local   _cCliFat		:= ""                                                      as character
	Local   _cLoja 		:= ""                                                      as character
	Local   _cFormaPgto 	:= ""                                                      as character
	Local   _cFasePrd       := ""                                                      as character
	Local   _nPosCpo        := 0                                                       as numeric
	Local   _cPicking       := ""                                                      as character
	Local   _dInicio        := CtoD("")                                                as date
	Local   _cHsInicio      := ""                                                      as character
	Local   _dFinal         := CtoD("")                                                as date
	Local   _cHsFinal       := ""                                                      as character
	Local   _cCdEmpWIS      := ""                                                      as character
	Local   _cLojaCredito   := ""                                                      as character
	Local   _cFaseRet       := ""                                                      as character
	Local   _cTP            := ""                                                      as character
	Local   _cTpPed         := ""                                                      as character
	Local   _Tipo           := ""                                                      as character
	Local   cLista          := ""                                                      as character
	Local   _Arm02          := .F.                                                     as logical
	Local   _lErroPrc       := .F.                                                     as logical
	Local   _cErroPrc       := ""                                                      as character
	Local   _aRegProc       := {}                                                      as array
	Local   _nRegAtual      := 0                                                       as numeric

	Private _lZerado      := .F.
	Private _aVS1Alt      := {}

	_dInicio 	:= Date()
	_cHsInicio 	:= SubsTr(Time(),1,5)
	_dFinal 	:= Date() 
	_cHsFinal	:= Substr(Time(),1,5)

	//Definir as fases que serao atendidas no processo
	_nPosCpo := AT(_cFaseConf, _cFaseOrc)
	If _nPosCpo == 0 
		MSGINFO( "Nao existe fase de orcamento no parametro Fase", "[ZPECF008] - Atencao" )
		Return()
	Endif

	//Begin Transaction
		//identifico os status que posso apagar
		_cFasePrd := SubsTr(_cFaseOrc, 1, _nPosCpo - 1) + " "

		//Verificar informa??es passadas no pergunte 
		If _nTodos <> 1   //Caso nao esteja informado todas as alternativas  devo avaliar as altenativas selecionadas
			//Verificarei nos itens contidos no VX5 e acrescentados nas perguntas
			For _nPos := 1 To Len(_aChave)
				//Verifico se esta marcado com Sim
				If _aChave[_nPos,4] > 0 .and. _aRet[_aChave[_nPos,4]] == 1 
					//Verifico se e Modal
					If _aChave[_nPos,1] == "Z01" 
						Aadd( _aWhereTra, _aChave[_nPos,2])  	
					ElseIf _aChave[_nPos,1] == "Z00"
						Aadd( _aWherePed,_aChave[_nPos,2])
					EndIf
				EndIf
			Next
			//ajustar para o Select 
			If Len( _aWhereTra) > 0
				cLista  := ArrTokStr(_aWhereTra, ",")
				_cWhere += " AND VS1.VS1_XTPTRA IN " + FormatIn(cLista, ",") + " " + CRLF	 	
			EndIf
			//ajustar para o Select 
			If Len( _aWherePed) > 0
				cLista  := ArrTokStr(_aWherePed, ",")
				_cWhere += " AND VS1.VS1_XTPPED IN " + FormatIn(cLista, ",") + " " + CRLF
			EndIf
			//Verifico caso nao tenha selecionado todos tem que ter informa??es dos selecionados
			If Empty(_cWhere)
				Aviso("AVISO","Nao foram selecionados itens para verificacao e ou opcao [Todos] ! ",{"Ok"})
				aAdd(_aOndaRel, {;
								_cAglutina  					       /*Num Aglutina*/      ;
								, _cLocal    					       /*Armazem*/           ;
								, NNR->NNR_DESCRI				       /*Desc Armazem*/      ;
								, _nTotByPass+_nRegProcess 		       /*Total Registros*/   ;
								, _nRegProcess 					       /*Selecionados*/      ;
								, _nProcessado 					       /*Lidos*/             ;
								, _nGerado 						       /*Gerados*/           ;
								, _nEnviado 					       /*Enviados*/          ;
								, _nEnviadoErr 					       /*Problemas de Envio*/;
								, DToC(_dInicio) + " as " + _cHsInicio /*Iniciado em*/       ;
								, DToC(_dFinal ) + " as " + _cHsFinal  /*Finalizado em*/     ;
					};
				)
				DisarmTransaction()
				Return()
			EndIf
		EndIf

		//Verificar por codigo de produto conforme solicitado por Ze DAC 21/12/2021
		If !Empty(_cCodProd)
			_cWhere += " AND EXISTS ( "  + CRLF
			_cWhere += "				SELECT "  + CRLF
			_cWhere += "					VS3.VS3_NUMORC "  + CRLF
			_cWhere += " 				FROM " + CRLF
			_cWhere += "					" + RetSQLName('VS3') +" VS3 "  + CRLF
			_cWhere += "				WHERE " + CRLF
			_cWhere += "						VS3.VS3_FILIAL = '"+ XFilial("VS3") + "' "	 + CRLF
			_cWhere += "					AND VS3.VS3_NUMORC = VS1.VS1_NUMORC  "	+ CRLF
			_cWhere += "					AND VS3.VS3_LOCAL  =  '" + _cLocal   + "' " + CRLF
			_cWhere += "				    AND VS3.VS3_CODITE =  '" + _cCodProd + "' "  + CRLF
			_cWhere += "					AND VS3.D_E_L_E_T_ =  ' ' "  + CRLF
			_cWhere += " ) " + CRLF
		EndIf

		If _nXBO == 1
			_cWhere += "AND VS1.VS1_XBO = 'S' " + CRLF
		ElseIf _nXBO == 2
			_cWhere += "AND VS1.VS1_XBO <> 'S' " + CRLF
		Else
			_cWhere += "AND VS1.VS1_XDTEPI = '" + Space(TamSX3("VS1_XDTEPI")[1]) + "' " + CRLF
		EndIf

		//verificar as fases ate o processamento da fase de conferencia
		_cStatus := ""

		//_cFaseOrc := "023RTZ"  //tratar somente as fase 0, 2, R no momento
		For _nPos := 1 to Len(_cFaseOrc)
			If SubsTr(_cFaseOrc,_nPos,1) == _cFaseConf
				Exit
			Endif
			_cStatus += "'" +SubsTr(_cFaseOrc,_nPos,1)+ "',"
		Next
		_cStatus := SubsTr(_cStatus,1,Len(_cStatus)-1)

		//acrecentado validacoes gerais
		_cWhere += 	" AND VS1.VS1_FILIAL = '" + FWxFilial("VS1")+ "' " + CRLF
		//caso seja armazem Franco da Rocha nao pode tratar com o numero do orcamento somente com o numero de aglutinacao DAC 02/02/2023
		_cWhere += 	fMontaSQL("VS1", "VS1_NUMORC", _cNumOrcDe, _cNumOrcAte)
		_cWhere += 	" AND VS1.VS1_TIPORC = '1' " + CRLF
		_cWhere += 	" AND VS1.VS1_XMARCA = '" + _cMarca + "' " + CRLF 
		_cWhere += 	" AND VS1.VS1_XPICKI = '" + Space(TamSX3("VS1_XPICKI")[1]) + "' " + CRLF
		_cWhere += 	fMontaSQL("VS1", "VS1_CLIFAT", _cCliFatDe, _cCliFatAte)
		_cWhere += 	fMontaSQL("VS1", "VS1_LOJA"  , _cLojaCFDe, _cLojaCFAte)
		
		If !Empty(_cStatus)
			_cWhere += 	" AND VS1.VS1_STATUS IN  (" +_cStatus+ ") " + CRLF
		EndIf
		_cWhere += 	fMontaSQL("VS1", "VS1_XDTIMP", DtOS(_dDataIni), DtOS(_dDataFim))
		
		_cWhere += 	" AND ( CASE  " + CRLF
		_cWhere += 	"			WHEN VS1_XDATOS <> ' ' THEN VS1_XDATOS " + CRLF
		_cWhere += 	"     		WHEN VS1_DATORC <> ' ' THEN VS1_DATORC " + CRLF
		_cWhere += 	"         	ELSE VS1.VS1_XDTIMP 				   " + CRLF
		_cWhere += 	"   	END) " + CRLF	
		_cWhere +=  fMontaSQL("", "VS1_DATORC", DtoS(_dDataIni), DtoS(_dDataFim))	
		/*
		VS1->VS1_STATUS == "0"  //Digitado
		VS1->VS1_STATUS == "2"	//Margem Pendente
		VS1->VS1_STATUS == "3"	//Avaliacao de Credito
		VS1->VS1_STATUS == "5"	//Aguardando Lib.Diverg.
		VS1->VS1_STATUS $ "RT"	//Aguardando Reserva
		VS1->VS1_STATUS == "F"	//liberacao para faturamento
		VS1->VS1_STATUS == "P"  //Pendente para O.S.
		VS1->VS1_STATUS == "L"	//Liberado para O.S.
		VS1->VS1_STATUS == "I"	//Importado para O.S.
		VS1->VS1_STATUS == "C"  //cancelado
		VS1->VS1_STATUS == "X"  //faturado  
		
		VS1_TIPOORC 1=Orcamento Pecas;2=Orcamento Oficina;3=Transferencia                                                                           
		VS1_STARES 1=Reservado;2=Parcialmente Reservado;3=Nao Reservado                                                                            
				//AND VS1_STARES NOT IN ('1,2')
		*/
		//pegar a conexao WIS
		//If  "_PRD" $ AllTrim(GetEnvServer())  //"PRODUCAO"  //.or. AllTrim(GetEnvServer()) == "PRIME"
		
		//	_cConectWis 		:= " WIS.V_ENDERECO_ESTOQUE@DBLINK_WISPROD "
		//Conforme solicitacao JC em reuniao com Sidnei RG colocar validacao de empresa relacionada a marca DAC 28/062022
		If AllTrim(_cMarca) $ "HYU_SBR"
			_cCdEmpWIS 	:= "1006"  //-- HYU SBR
		ElseIf AllTrim(_cMarca) $ "CHE"  //1002 CHE
			_cCdEmpWIS	:= "1002"  //-- HYU SBR
		ElseIf AllTrim(_cMarca) $ "CHA"  //1002 CHE
			_cCdEmpWIS	:= "1008"  //-- HYU SBR
		EndIf
		//_cConectWis := "%"+_cConectWis+"%"
		//_cCdEmpresa := "%"+_cCdEmpresa+"%"
		//CRIO O NUMERO DA AGLUTINACAO E CONFIRMO PARA NAO PERDER O PONTEIRO
		//somente criar numero de aglutinacao no processo normal nao do armazem FDR DAC 02/02/2023
		_cAglutina := GETSX8NUM("VS1","VS1_XAGLU")
		VS1->(ConfirmSx8())

		//Caso o usuario informe a numeracao do orcamentono parametor inicial e final nao executar como bypass DAC 
		If !Empty(_cNumOrcDe) .or.  (!"Z" $ _cNumOrcAte .OR. !_cNumOrcAte = Replicate("9",Len(_cNumOrcAte)))
			_nByPass := 2
		Endif	

		_nTotByPass := 0

		If Len(aOrcArm02) > 0
			cLista := ""
			aEval(aOrcArm02, {|x| cLista += IIF(AllTrim(x[2]) == AllTrim(_cLocal), x[1] + ",", "")})
			cLista  := SubStr(cLista, 1,Len(cLista) - 1)
			_cWhere := "AND (1=1 " + _cWhere + ") OR (VS1.VS1_NUMORC IN " + FormatIn(cLista, ",") + ")"
		Endif

		If !Empty(_cClienteBC)
			_cWhere := 	" AND (1=1 " + _cWhere + ") AND VS1.VS1_CLIFAT || VS1.VS1_NUMORC NOT IN (" + substr(_cClienteBC,1,len(_cClienteBC)-1 ) + ") "
		EndIf	

		_dInicio 	:= Date()
		_cHsInicio 	:= SubsTr(Time(),1,5)
		_cWhere 	:= "%"+_cWhere+"%"
		//Popular tabela temporaria, irei colocar apenas um unico registro
		BeginSql Alias _cAliasTRB //Define o nome do alias temporario 
			%NoParser%
			WITH DADOS AS 	(
							SELECT NVL(VS1.R_E_C_N_O_, 0) AS NREGVS1 	
								, VS1.VS1_XTPPED 						
								, VS1.VS1_XTPTRA 						
								, VS1.VS1_CLIFAT 							
								, VS1.VS1_LOJA							
								, VS1.VS1_FORPAG						
								, VS1.VS1_VTOTNF						
								, CASE 									
										WHEN TRIM(VS1.VS1_XDATOS) IS NOT NULL THEN VS1.VS1_XDATOS 	
										WHEN TRIM(VS1.VS1_DATORC) IS NOT NULL THEN VS1.VS1_DATORC	
										ELSE VS1.VS1_XDTIMP 			
								END AS VS1DTPESQ						
								, CASE 									
										WHEN NVL(VS1.VS1_HORTRI, 0) > 0 THEN SUBSTR(LPAD(TO_CHAR(VS1.VS1_HORTRI), 4, '0'), 1, 2) || ':' || SUBSTR(LPAD(TO_CHAR(VS1.VS1_HORTRI), 4, '0'), 3, 2)	
										WHEN NVL(VS1.VS1_HORORC, 0) > 0 THEN SUBSTR(LPAD(TO_CHAR(VS1.VS1_HORORC), 4, '0'), 1, 2) || ':' || SUBSTR(LPAD(TO_CHAR(VS1.VS1_HORORC), 4, '0'), 3, 2)	
										ELSE NVL(VS1.VS1_XHSIMP, ' ')	
								END AS VS1HSPESQ						
								, VS1.VS1_XDATOS						
								, VS1.VS1_DATORC						
								, VS1.VS1_XDTIMP						
								, VS1.VS1_HORTRI						
								, VS1.VS1_HORORC						
								, VS1.VS1_XHSIMP						
								, VX5Z03.VX5_CODIGO						
								, VX5Z03.VX5_DESCRI		
								, VS1.VS1_XBO				
								, NVL(TO_NUMBER(SX5.X5_DESCRI DEFAULT 0 ON CONVERSION ERROR), 0) AS LIMITE_SX5 	
							FROM %Table:VS1% VS1						
							INNER JOIN %Table:VX5% VX5Z03 				
								ON 	VX5Z03.%notDel%  					
								AND VX5Z03.VX5_FILIAL =  %xFilial:VX5% 	
								AND VX5Z03.VX5_CHAVE  = 'Z03' 			
								AND VX5Z03.VX5_CODIGO = VS1.VS1_XTPPED 	
							LEFT JOIN %Table:SX5% SX5 					
								ON 	SX5.%notDel% 						
								AND SX5.X5_FILIAL =  %xFilial:SX5% 		
								AND SX5.X5_TABELA  = 'ZL'				
								AND SX5.X5_CHAVE   = VX5Z03.VX5_CODIGO	
							WHERE VS1.%notDel%							
								%Exp:_cWhere%							
							)											
			SELECT 	NREGVS1,
					VS1_XTPPED,
					VS1_XTPTRA,
					VS1_CLIFAT,
					VS1_LOJA,
					VS1_FORPAG,
					VS1DTPESQ,
					VS1HSPESQ,
					VS1_XDATOS,
					VS1_DATORC,
					VS1_XDTIMP,
					VS1_HORTRI,
					VS1_HORORC,
					VS1_XHSIMP,
					VX5_CODIGO,
					VS1_VTOTNF,
					LIMITE_SX5											
			FROM DADOS													
			ORDER BY 	VX5_DESCRI 
						, VS1_XTPTRA 
						, VS1DTPESQ 
						, VS1HSPESQ  
						, VS1_CLIFAT 
						, VS1_LOJA 
						, VS1_FORPAG

		EndSql
		//GAP728 - Onda de picking considere a data da OS para priorizacao
		//Será validado conforme verificação de Datas  DAC 11/09/2026 retirado where acima
		//			,VS1.VS1_XDTIMP
		//			,VS1.VS1_XHSIMP
		//	ORDER BY VX5Z03.VX5_DESCRI, VS1.VS1_XTPTRA,VS1.VS1_XDTIMP, VS1.VS1_XHSIMP, VS1.VS1_CLIFAT, VS1.VS1_LOJA, VS1.VS1_FORPAG 

		//Retirado gravar msg valor minimo na observação conforme solicitação DAC 16/09/2026
		//	WHERE VS1_XBO = 'S' AND ( LIMITE_SX5 = 0 OR VS1_VTOTNF >= LIMITE_SX5 ) 		

		If (_cAliasTRB)->(Eof())  
			Aviso("AVISO","Nao foram encontrados orcamentos ! ",{"Ok"})
			_lRet := .F.
			aAdd(_aOndaRel, {;
							_cAglutina  					       /*Num Aglutina*/      ;
							, _cLocal    					       /*Armazem*/           ;
							, NNR->NNR_DESCRI				       /*Desc Armazem*/      ;
							, _nTotByPass+_nRegProcess 		       /*Total Registros*/   ;
							, _nRegProcess 					       /*Selecionados*/      ;
							, _nProcessado 					       /*Lidos*/             ;
							, _nGerado 						       /*Gerados*/           ;
							, _nEnviado 					       /*Enviados*/          ;
							, _nEnviadoErr 					       /*Problemas de Envio*/;
							, DToC(_dInicio) + " as " + _cHsInicio /*Iniciado em*/       ;
							, DToC(_dFinal ) + " as " + _cHsFinal  /*Finalizado em*/     ;
				};
			)		
			DisarmTransaction()
			Return()
		Endif

		(_cAliasTRB)->(DbGotop())	

		Count To _nRegProcess

		_oSay:SetText(StrZero(_nRegProcess,7)+" Registros - Reg. Lidos " + StrZero(_nProcessado,7)+ " Reg. Gerados "+StrZero(_nGerado,7)  )
		ProcessMessage() 

		(_cAliasTRB)->(DbGotop())

		While (_cAliasTRB)->(!Eof())

			VS1->(DbGoto((_cAliasTRB)->NREGVS1))

			If ( (_cAliasTRB)->VS1_XDTIMP + (_cAliasTRB)->VS1_XHSIMP ) > ( Dtos(_dDtaOnda) + _cHoraOnda )
				_cObs := "ORCAMENTO IGNORADO DEVIDO A IMPORTACAO NO PROTHEUS SER POSTERIOR AO INICIO DA ONDA." + CRLF
				VS1->(DbGoto((_cAliasTRB)->NREGVS1))
				VS1->(RecLock("VS1",.F.))
				VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
				VS1->(MsUnlock())
				(_cAliasTRB)->(DbSkip())
				Loop
			EndIf

			_Arm02 := .F.
			If _cLocal == '02'			
				If Select(_cAliasTP) <> 0
					(_cAliasTP)->(DbCloseArea())
				Endif  
				
				_cTpPed := (_cAliasTRB)->VS1_XTPPED

				BeginSql Alias _cAliasTP //Define o nome do alias temporario 
					SELECT 	
						VX5.VX5_CHAVE,
						VX5.VX5_CODIGO,
						VX5.VX5_DESCRI
					FROM  
						%Table:VX5% VX5 
					WHERE 	
							VX5.VX5_FILIAL 	=  %xFilial:VX5% 
						AND VX5.VX5_CHAVE 	= 'Z06'
						AND VX5.VX5_CODIGO 	= %Exp:_cTpPed%
						AND VX5.%notDel%
					ORDER BY 
						VX5.VX5_CHAVE, 
						VX5.VX5_CODIGO	
				EndSql

				_Arm02 := .F.
				If (_cAliasTP)->(!Eof())
					_Arm02 := .T.
				EndIf

				(_cAliasTP)->(DbCloseArea())

				If !_Arm02
					_cObs := "PROCESSANDO ARMAZEM -> "+ _cLocal + " O tipo do pedido nao existe na tabela VX5 - ARMAZEM IGNORADO" + CRLF
					VS1->(DbGoto((_cAliasTRB)->NREGVS1))
					VS1->(RecLock("VS1",.F.))
					VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
					VS1->(MsUnlock())
					(_cAliasTRB)->(DbSkip())
					Loop
				Endif
			Endif

			//organizar para geracao do Picking apos o acumuo dos orcamentos DAC 14/06/2022
			_cTipoPed		:= (_cAliasTRB)->VS1_XTPPED
			_cTipoModal		:= (_cAliasTRB)->VS1_XTPTRA
			_cCliFat		:= (_cAliasTRB)->VS1_CLIFAT
			_cLoja 			:= (_cAliasTRB)->VS1_LOJA
			_cFormaPgto 	:= (_cAliasTRB)->VS1_FORPAG
			_cTP 			:= AllTrim(Posicione("VX5", 1, XFilial("VX5") + "Z07" + PadR( AllTrim((_cAliasTRB)->VS1_XTPPED), TamSX3("VX5_CODIGO")[1] ), "VX5_CODIGO")) 
			_aVS1			:= {}
			_aVS1Alt        := {}
			_lSepara		:= .F.
			_lValCred 		:= .T.
			_nLimAvalia 	:= 0
			//DAC montar um while com controle do order by para pickin
			//Guardo orcamentos para poder agrrupar os produtos nos itens
			While (_cAliasTRB)->(!Eof());
				.And. _cTipoPed   	== (_cAliasTRB)->VS1_XTPPED;
				.And. _cTipoModal 	== (_cAliasTRB)->VS1_XTPTRA;
				.And. _cCliFat  	== (_cAliasTRB)->VS1_CLIFAT;
				.And. _cLoja 		== (_cAliasTRB)->VS1_LOJA  ;
				.And. _cFormaPgto 	== (_cAliasTRB)->VS1_FORPAG

				VS1->(DbGoto((_cAliasTRB)->NREGVS1))

				If VS1->VS1_CLIFAT + VS1->VS1_NUMORC $ _cClienteBC
					(_cAliasTRB)->(DbSkip())
					Loop					
				EndIf

				If _cAglutina != VS1->VS1_XAGLU
					nLoc := aScan(_aOndaRel, {|x| x[1] == VS1->VS1_XAGLU .And. x[2] == _cLocal})
					If nLoc > 0
						_aOndaRel[nLoc,5] += 1
						_aOndaRel[nLoc,6] += 1
					Else
						aAdd(_aOndaRel, {;
										VS1->VS1_XAGLU  		               /*Num Aglutina*/      ;
										, _cLocal    					       /*Armazem*/           ;
										, NNR->NNR_DESCRI				       /*Desc Armazem*/      ;
										, _nTotByPass+_nRegProcess 		       /*Total Registros*/   ;
										, 1       					           /*Selecionados*/      ;
										, 1 					               /*Lidos*/             ;
										, _nGerado 						       /*Gerados*/           ;
										, _nEnviado 					       /*Enviados*/          ;
										, _nEnviadoErr 					       /*Problemas de Envio*/;
										, DToC(_dInicio) + " as " + _cHsInicio /*Iniciado em*/       ;
										, DToC(_dFinal ) + " as " + _cHsFinal  /*Finalizado em*/     ;
							};
						)
					EndIf
				EndIf

				_lRet		 := .T.
				_lZerado     := .F.
				_aMensAglu	 := {}
				_aVS1Alt     := {}
				_lInconSaldo := .F.  //inconsistencias com saldo serao as unicas que gravarao XBO = S conforme alinhado com Ze 04/02/2022  DAC 04/02/2022
				_nProcessado++

				VS1->(RecLock("VS1",.F.))
				VS1->VS1_OBSAGL	:= Upper(_cMsgRollBack) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
				VS1->(MsUnlock())

				aAdd(_aRollBack, (_cAliasTRB)->NREGVS1)
				aAdd(_aRegProc , (_cAliasTRB)->NREGVS1)
				_nRegAtual := (_cAliasTRB)->NREGVS1

				If !Softlock("VS1") // Travar Registro do VS1
					Help( , ,OemToAnsi(STR0028),,OemToAnsi("Nao Foi possavel travar registro orcamento "+VS1->VS1_NUMORC+" para processamento a operacao sera abortada !"),4,1) //Atencao / "Nao Foi ossivel travar registro para processamento a operacao sera abortada !
					_lRet 	:= .F.
					//DisarmTransaction()
					Return()
				EndIf

				If VS1->VS1_VTOTNF == 0
					_cObs := "Orcamento "+ AllTrim(VS1->VS1_NUMORC) +" com Total Zerado, nao sera separado  referente a Onda "+_cAglutina+" !"

					VS1->(RecLock("VS1",.F.))
					VS1->VS1_STATUS := "0"
					VS1->VS1_XBO    := "E"
					VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
					VS1->(MsUnlock())

					(_cAliasTRB)->(DbSkip())
					Loop
				EndIf

				If !VS1->VS1_STATUS $ _cFasePrd
					(_cAliasTRB)->(DbSkip())
					Loop
				Endif		
				//No caso de ja possuir reserva aguardar
				If VS1->VS1_STATUS $ "R_T"
					VS1->(RecLock("VS1",.F.))
					_cObs			:="Orcamento "+ AllTrim(VS1->VS1_NUMORC) +" esta com reserva, nao sera separado  referente a Onda "+_cAglutina+" !
					VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
					VS1->(MsUnlock())
					(_cAliasTRB)->(DbSkip())
					Loop
				Endif
				//Validar Valor Minimo
				If (_cAliasTRB)->LIMITE_SX5 > 0 .And. VS1->VS1_VTOTNF < (_cAliasTRB)->LIMITE_SX5
					VS1->(RecLock("VS1",.F.))
					_cObs			:="Orcamento "+ AllTrim(VS1->VS1_NUMORC) +" com valor "+AllTrim(cValtoChar(VS1->VS1_VTOTNF))+", menor que o Valor minimo "+AllTrim(cValtoChar((_cAliasTRB)->LIMITE_SX5))+" permitido, ref. onda "+_cAglutina+" !"
					VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
					VS1->(MsUnlock())
					(_cAliasTRB)->(DbSkip())
					Loop
				Endif 
				//Conforme e-mail Ze devido a problemas com o Padrao necessario voltar para o status "0" quando estiver com "3" 25/04/2022 
				//Estamos com um problema no padrao conforme abaixo e, acredito que como paliativo, ate que seja feita essa correcao, o ideal seria que, todos Orc.Fases no status ?3? que estejam no parametro da rotina de Separacao, retornem para status ?0? antes da chamada da funcao de an?lise de credito do padrao evitando o bloqueio indevido dos mesmos.
				If VS1->VS1_STATUS == "3"
					VS1->(RecLock("VS1",.F.))
					VS1->VS1_STATUS := "0"
					VS1->VS1_DATALT := Date()
					VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)
					VS1->(MsUnlock())
				EndIf
				//somente validar se nao for transferEncia o tipo de pedido, esta transferEncia sera de Barueri para FDR DAC 08/02/2023
				If Empty(_cTPedTransf) .Or. AllTrim(VS1->VS1_XTPPED) <> _cTPedTransf
					//Verificar se existe divergEncia de Tabela
					If U_XVERTABPreco ((_cAliasTRB)->VS1_CLIFAT, _cLoja, VS1->VS1_NUMORC )
						VS1->(DbGoto((_cAliasTRB)->NREGVS1))
						//Recalcular valores
						If !VS1->(U_ORCCALFIS(VS1->VS1_NUMORC /*_cNumOrc*/,/*_lAtuaPreco*/))
							VS1->(DbGoto((_cAliasTRB)->NREGVS1))
							VS1->(RecLock("VS1",.F.))
							_cObs			:="Nao foi possivel recalcular valores deste orcamento referente a Onda "+_cAglutina+" ! "
							_cObs			+= CRLF + "Favor Verificar os valores dos itens  ! "
							VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF  + AllTrim(VS1->VS1_OBSAGL)
							VS1->(MsUnlock())
							(_cAliasTRB)->(DbSkip())
							Loop
						Endif
					Endif
					//ENDIF
					//Verificar Fases
					If "2" $ _cFaseOrc  //somente se estiver na fase do orcamento conforme alinhado com Ze 30/11/2021
						U_XFASEORC("2")  //Verifica se passa pela Fase MARGEM DE LUCRO
						If VS1->VS1_STATUS == "2"
							_lRet := .F. 
						EndIf	
					Else
						//Conforme Jose TOTVS caso esteja nesta fase voltar para zero se nao 01/12/2021 
						If VS1->VS1_STATUS == "2"
							VS1->(RecLock("VS1",.F.))
							VS1->VS1_STATUS := "0"
							VS1->VS1_DATALT := Date()
							VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)
							VS1->(MsUnlock())
						EndIf
					EndIf
				Endif	
				//Verifica Saldos 
				If _lRet
					_aBackOrder 	:= {}
					_lInconSaldo 	:= .F.  //inconsistencias com saldo serco as unicas que gravarao XBO = S conforme alinhado com Ze 04/02/2022  DAC 04/02/2022
					Begin Transaction
						//Caso esteja com bloqueio de limite verificar se e possivel utilizar o limite para os itens existentes em quanto o valor estiver atendendo a quantidade
						If _lRet .and. !Empty(_cTPedTransf) .And. AllTrim(VS1->VS1_XTPPED) == _cTPedTransf
							If !ZPECF8TVS3(VS1->VS1_NUMORC, VS1->VS1_XMARCA, @_aBackOrder, _cConectWis, _cCdEmpWIS, _cLocal, _cTPedTransf)
								_lRet 		 := .F.
								_lInconSaldo := .T.
								_aVS1Alt      := {}
								Disarmtransaction()
							EndIf  
						ElseIf _lRet
							If !ZPECF08VS3(VS1->VS1_NUMORC, VS1->VS1_XMARCA, @_aBackOrder, _cConectWis, _cCdEmpWIS, _cLocal)
								_lRet 		 := .F.
								_lInconSaldo := .T.
								_aVS1Alt      := {}
								Disarmtransaction()
							EndIf  
							VS1->(DbGoto((_cAliasTRB)->NREGVS1))
							//Caso esteja com bloqueio de limite verificar se e possivel utilizar o limite para os itens existentes em quanto o valor estiver atendendo a quantidade
							If _lRet 
								//Verifica Limite de Credito

								_Tipo := U_zTpPed( VS1->VS1_XTPPED )
								If  VS1->VS1_XTPPED == _Tipo  //  Cintia Araujo 17/03/2025
									_lRet 		:= .T.   
									_lValCred 	:= .T.
								Else
								//AJUSTE PARA UTILIZAR LIMITE DE CR?DITO PARCIAL - RETIRADO CALCULO DAC 09/12/2022
									If "3" $ _cFaseOrc  //somente se estiver na fase do orcamento conforme alinhado com Ze 30/11/2021
										_cFaseRet := U_XFASEORC("3" /*_cFase*/, /*_cGrupo*/, /*_cCodPro*/, @_nLimAvalia) //Verifica se passa pela Fase Limite de Credito
										If Empty(_cFaseRet)  //quando retorna em branco nao conseguiu definir limite de credito
											_lRet 		:= .F.   
											_lValCred 	:= .F.
											_aVS1Alt      := {}
											Disarmtransaction()
										EndIf
									Else
										//Conforme Jose TOTVS caso esteja nesta fase voltar para zero se nao 01/12/2021 
										If VS1->VS1_STATUS == "3"
											_cObs := "Nao foi possivel recalcular valores deste orcamento referente a Onda "+_cAglutina+" ! "
											_cObs += CRLF + "Favor Verificar os valores dos itens  ! "
											aAdd(_aMensAglu, _cObs)							
											fSZ1Alt("VS1_STATUS", "0")
											fSZ1Alt("VS1_DATALT", Date())
											fSZ1Alt("VS1_XHRALT", SubsTr(Time(),1,5))
											//_lRet	:= .F.  DEIXAR CONTINUAR
										EndIf
									EndIf
								EndIf

								VS1->(DbGoto((_cAliasTRB)->NREGVS1))
								//Utilizar limite de credito Parcial
								//PEC031 - Limite de Credito - Revitalizacao
								If _lRet .And. "3" $ _cFaseOrc  .And. _cFaseRet == "3" //somente se estiver na fase do orcamento conforme alinhado com Ze 30/11/2021
									_cLojaCredito := U_XLJLCREDito((_cAliasTRB)->VS1_CLIFAT)  //funcao ja posiciona SA1
									//"1=Credito Disponivel;2=Falta de Saldo;3=Titulos Em Atraso;4=Credito Vencido;5=Bloqueado
									If Empty(_cLojaCredito)
										_lRet     := .F.
										_lValCred := .F.
										_cObs     := "Nao a cliente configurado para limite de credito!"
										aAdd(_aMensAglu, _cObs)											
									Else	
										_Tipo := U_zTpPed( VS1->VS1_XTPPED )
										//1=Credito Disponivel;2=Falta de Saldo;3=Titulos Em Atraso;4=Credito Vencido;5=Bloqueado
										If  VS1->VS1_XTPPED == _Tipo  //  Cintia Araujo 17/03/2025
											lRet := .T.
											_aVS1Alt := {}
											//Disarmtransaction()
										ElseIf  (SA1->A1_XSTAFP $ "1" .OR. (SA1->A1_XSTAFP == "3" .AND. SA1->A1_XBLQVEN == "2") ) //.AND. _nLimAvalia > 0 
											//Caso ainda esteja bloqueado deveratentar liberar o limite de cr?dito que possui
											VS1->(DbGoto((_cAliasTRB)->NREGVS1))
											If !ZPECF08LCC(VS1->VS1_NUMORC,_nLimAvalia, _aBackOrder) // rabelo
												_lRet     := .F.
												_lValCred := .F.
											EndIf
											//EndIf
										Else
											_lRet := .F.
											_cObs := "Nao a saldo para a faturar !"
											aAdd(_aMensAglu, _cObs)		
										EndIf
									EndIf
									If !_lRet
										_lValCred := .F.
										_aVS1Alt := {}
										Disarmtransaction()	
									EndIf
								ElseIf _cFaseRet == "3"
									aAdd(_aMensAglu, "Nao foi possivel realizar liberacao parcial!")
									fSZ1Alt("VS1_STATUS", "3")
									fSZ1Alt("VS1_XBO"   , "N")
									fSZ1Alt("VS1_DATALT", Date())
									fSZ1Alt("VS1_XHRALT", SubsTr(Time(),1,5))
									DisarmTransaction()								
								EndIf	
							EndIf	
						Endif   //Fim tratamento por tipo pedido transferencia FDR
						
						//Atualiza fase para Separacao e se necessario gera Backorder
						//Retorno para o registro VS1 pode ter sido disposicionado DAC 20/06/2022
						//Mesmo que esta bloqueado por limite de credito deixo fazer o carregamento devido os arquivos em bakorder
						VS1->(DbGoto((_cAliasTRB)->NREGVS1))
						If _lRet .and. !ZPECF08CAR(VS1->VS1_NUMORC, @_aBackOrder, @_aSeqVS3,(_cAliasTRB)->NREGVS1, @_aVS3Reg, _cLocal)
							_lRet := .F.
							_aVS1Alt := {}
							Disarmtransaction()
						EndIf	

						//Cria separacao e faz reserva
						If _lRet  .And. VS1->VS1_STATUS <> "3"  //somente deixar criar se nao for bloqueio de credito
							_lRet := U_XOFUNLIB(VS1->VS1_NUMORC, _aSeqVS3, _aVS3Reg) 
							If !_lRet
								aAdd(_aMensAglu, "Rollback devido ao orcamento nao estar disponivel para separacao!")
								fSZ1Alt("VS1_STATUS", "0")
								fSZ1Alt("VS1_DATALT", Date())
								fSZ1Alt("VS1_XHRALT", SubsTr(Time(),1,5))						
								Disarmtransaction()
							EndIf	
						Endif

					End Transaction
				EndIf	

				//Retorno para o registro VS1 pode ter sido disposicionado DAC 20/06/2022
				VS1->(DbGoto((_cAliasTRB)->NREGVS1))
				//indicacao para preparar a separacao
				//_cAglutina:=_cAglutina
				If _lRet
					Aadd(_aVS1, (_cAliasTRB)->NREGVS1 )
					_lSepara	:= .T.
					_nGerado  	++
				Endif

				//gravar informacoes no VS1
				_cObs := 	Upper("Aglutinado/Separacao "+ _cAglutina +" em "+ DtoC(Date()) +" "+ ;
							SubsTr(Time(),1,5) +" hs." +If(_lRet," com sucesso "," nao realizado")) + CRLF
				_cObs += "PROCESSANDO ARMAZEM -> "+ _cLocal + CRLF
				
				If Len(_aMensAglu) > 0
					For _nPos := 1 To Len(_aMensAglu)
						If !Empty(_aMensAglu[_nPos])
							_cObs += Upper((_aMensAglu[_nPos]) + CRLF)
						EndIf	
					Next
				EndIf

				If _cAglutina != VS1->VS1_XAGLU
					nLoc := aScan(_aOndaRel, {|x| x[1] == VS1->VS1_XAGLU .And. x[2] == _cLocal})
					If nLoc > 0
						_aOndaRel[nLoc,5] -= 1
						_aOndaRel[nLoc,6] -= 1

						If _aOndaRel[nLoc,5] <= 0 .AND. _aOndaRel[nLoc,6] <= 0
							aDel(_aOndaRel, nLoc)
							aSize(_aOndaRel, Len(_aOndaRel)-1)
						EndIf
					EndIf
				EndIf

				VS1->(RecLock("VS1",.F.))

				For nI := 1 To Len(_aVS1Alt)
					If FieldPos(_aVS1Alt[nI, 1]) > 0
						&("VS1->" + _aVS1Alt[nI, 1]):= _aVS1Alt[nI, 2]
					EndIf
				End

				VS1->VS1_XAGLU 	:= _cAglutina  //Gravar o numero da Aglutinacao
				VS1->VS1_XDTAGL	:= Date()
				VS1->VS1_XHSAGL	:= Time()
				VS1->VS1_XUSUGL	:= RetCodUsr()
				VS1->VS1_OBSAGL	:= _cObs + CRLF  + AllTrim(VS1->VS1_OBSAGL)
				VS1->VS1_DATALT := Date()
				VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)

				If _lZerado
					VS1->VS1_XBO	:= "E"
					VS1->VS1_STATUS := "0"
					_lRet           := .F.
				ElseIf !_lValCred .and. !_lRet 
					VS1->VS1_XBO	:= "N"
					VS1->VS1_STATUS := "3"
					_lBloqCredito   := .T.
					_cClienteBC     += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"
				ElseIf _lInconSaldo //.And. VS1->VS1_XBO <> "S" 
					VS1->VS1_XBO	:= "S"
					VS1->VS1_STATUS := "0"
					_cOrcSaldoInc   += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"
				ElseIf !_lInconSaldo .And. _lRet
					VS1->VS1_XBO    := "N"
					_lBloqCredito   := .T.
					//_cOrcSaldoInc   += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"
					_cClienteBC     += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"
				ElseIf _lValCred .and. _lRet 
					VS1->VS1_OBSAGL	:= "ORÇAMENTO FINALIZADO NO ARMAZEM " + _cLocal + CRLF  + AllTrim(VS1->VS1_OBSAGL)
					_cClienteBC     += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"
				EndIf	

				VS1->(MsUnlock()) // Retirar SoftLock do VS1

				(_cAliasTRB)->(DbSkip())
				_oSay:SetText(StrZero(_nRegProcess,7)+" Registros - Reg. Lidos " + StrZero(_nProcessado,7)+ " Reg. Gerados "+StrZero(_nGerado,7)  )
				ProcessMessage() 

				If Empty(_cTP)  //Solicitado pelo Felipe 21/09/26
					Exit
				Endif 
			EndDo
		EndDo
	//End Transaction

	//Garantir que ira retirar o lock
	VS1->(MsUnlock()) // Retirar SoftLock do VS1
	If _lSepara
		//Gera o numero do picking para envio RG LOG
		_cPicking := U_XGERPIK2( _aVS1 )  //Enviar separacao para aglutinacao ZPECFUNA cria um numero de picking antes do envio para separacao
		//Caso nao gere Picking retornar para status 0
		If Empty(_cPicking)	
			For _nPos := 1 To Len(_aVS1)
				VS1->(DbGoto(_aVS1[_nPos]))
				U_XRETSTVS1(VS1->VS1_NUMORC, /*_lTela*/)
			Next
			_lSepara	:= .F.
			_nGerado  	--
		//Envia o picking pata a RG LOG
		Else
			StartJob("U_ZWSR007",GetEnvServer(),.F.,_cAglutina, _cPicking, /*_lDataEnv*/, cEmpAnt, cFilAnt, /*_aMens*/)
		EndIf
	EndIf

	//Verifica se existe picking pendente ao qual nao foi enviado
	_dFinal 	:= Date() 
	_cHsFinal	:= Substr(Time(),1,5)
	//GAP098 caso nao gerou processo nao verificar picking
	If _nGerado > 0
		Sleep(10000) //aguardar um momento para inicializar reprocesso assim nao causa sobreposicao	
		//Funcao para reprocessar envio RGLOG
		StartJob("U_XFUNPRRGlog",GetEnvServer(),.F.,_cAglutina, cEmpAnt, cFilAnt, /*_nReprocessado*/, /*_oSay*/)
	Endif

	//GAP098 caso nao gerou processo nao verificar picking
	_nEnviado 		:= 0 	/*Enviados*/ 
	_nEnviadoErr 	:= 0 	/*Problemas de Envio*/ 

	If _nGerado > 0
		Sleep(30000) //aguardar um momento para inicializar reprocesso assim nao causa sobreposicao	
		_nEnviado 		:= XCONTERGLog( _cAglutina ) 	/*Enviados*/ 
		_nEnviadoErr 	:= XCONTIRGLog( _cAglutina ) 	/*Problemas de Envio*/ 
	Endif

	//Guardar dados para mostrar no final
	NNR->(DbSetOrder(1)) //NNR_FILIAL+NNR_CODIGO                                                                                                                                           
	NNR->(MsSeek(XFilial("NNR")+_cLocal))

	aAdd(_aOndaRel, {;
					_cAglutina  					       /*Num Aglutina*/      ;
					, _cLocal    					       /*Armazem*/           ;
					, NNR->NNR_DESCRI				       /*Desc Armazem*/      ;
					, _nTotByPass+_nRegProcess 		       /*Total Registros*/   ;
					, _nRegProcess 					       /*Selecionados*/      ;
					, _nProcessado 					       /*Lidos*/             ;
					, _nGerado 						       /*Gerados*/           ;
					, _nEnviado 					       /*Enviados*/          ;
					, _nEnviadoErr 					       /*Problemas de Envio*/;
					, DToC(_dInicio) + " as " + _cHsInicio /*Iniciado em*/       ;
					, DToC(_dFinal ) + " as " + _cHsFinal  /*Finalizado em*/     ;
		};
	)
	For _nPos := 1 To Len(_aOndaRel)
		_aOndaRel[_nPos, 08] := XCONTERGLog( _cAglutina )
		_aOndaRel[_nPos, 09] := XCONTIRGLog( _cAglutina )
		_aOndaRel[_nPos, 11] := DToC(_dFinal ) + " as " + _cHsFinal
	Next

	If Select(_cAliasTRB) <> 0
		(_cAliasTRB)->(DbCloseArea())
	Endif

	//Transacao ja desfeita: a gravacao abaixo e efetivada e nao se perde no rollback
	If _lErroPrc
		_lRet      := .F.
		_cErroOnda := _cErroPrc
		ZPECF08QDA(_aRegProc, _nRegAtual, _cErroPrc, _cLocal)
	EndIf

Return _lRet

/*/{Protheus.doc} ZPECF08QDA
Grava no VS1 (VS1_OBSAGL) a mensagem de queda do processamento.
Deve ser chamada FORA da transacao, apos o rollback, para que a gravacao seja efetivada.
@type function
@author Luiz Alves Felizardo
@since 23/09/2026
@param aRegProc, array, RECNOs dos orcamentos lidos no processamento (desfeitos pelo rollback)
@param nRegAtual, numeric, RECNO do orcamento em processamento no momento da queda
@param cErro, character, Mensagem do erro
@param cLocal, character, Armazem em processamento
/*/
Static Function ZPECF08QDA(aRegProc, nRegAtual, cErro, cLocal)

	Local nZ   := 0  as numeric
	Local cObs := "" as character

	For nZ := 1 To Len(aRegProc)
		VS1->(DbGoto(aRegProc[nZ]))
		If VS1->(Eof())
			Loop
		EndIf

		cObs := "QUEDA NO PROCESSAMENTO DA ONDA " + _cAglutina + " EM " + DtoC(Date()) + " " + SubStr(Time(),1,5) + " HS." + CRLF
		cObs += "PROCESSANDO ARMAZEM -> " + cLocal + CRLF
		If aRegProc[nZ] == nRegAtual
			cObs += "ERRO OCORREU DURANTE O PROCESSAMENTO DESTE ORCAMENTO." + CRLF
		EndIf
		cObs += "ALTERACOES DESFEITAS (ROLLBACK). ORCAMENTO DEVE SER REPROCESSADO." + CRLF
		cObs += cErro + CRLF

		VS1->(RecLock("VS1",.F.))
		VS1->VS1_OBSAGL := cObs + CRLF + AllTrim(VS1->VS1_OBSAGL)
		VS1->(MsUnlock())
	Next

Return

/*/{Protheus.doc} ZPECF08VS3
Responsavel por verificar se pode liberar o orcamento para carregamento
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@param 		cNumOrc, character, Numero do orcamento 
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@menu       Nao Informado
@return		logical, Verdadeiro ou falso  
@history    28/12/2021, DAC, Alterado para verificar se existe saldo em codigos alternativos (IT.REL/SUBST/CORRELATO) + Consulta WIS
			GAP_PECCD01 - Controle de Validade de Produtos com Inm V1.
			DAC - 02/02/2023
			GAP 		- Incluido armazem para verificacao onda FDR
			DAC 08/08/2023
			GAP			- Incluindo validacao tipo de Pedido para transferEncia Barueri para FDR
/*/
Static Function	ZPECF08VS3(_cNumOrc, _cMarca, _aBackOrder, _cConectWis, _cCdEmpWIS, _cLocal, _nLimDesc)  

	Local   _lRet 		  := .F.                                              as logical
	Local   _lSepara	  := .F.                                              as logical
	Local   _lParcial	  := .F.                                              as logical
	Local   _cAliasPesq	  := GetNextAlias()                                   as character
	Local   _cArmazem	  := _cLocal                                          as character
	Local   _aBak		  := {}                                               as array
	Local   _cValidItSubs := Upper(AllTrim(SuperGetMV( "CMV_PEC022"  ,,"" ))) as character //valida item substituto
	Local   _nPos         := 0                                                as numeric
	Local   _cGrupo       := ""                                               as character
	Local   _nSaldoSB2	  := 0                                                as numeric
	Local   _nI			  := 0                                                as numeric
	Local   _nQtdeItem    := 0                                                as numeric
	Local   _cCodProd     := ""                                               as character
	Local   _nQtdePrd     := 0                                                as numeric
	Local   _nQtdeParc    := 0                                                as numeric
	Local   _lZera        := .F.                                              as logical
	Local   _cObs         := ""                                               as character
	Local   _nSAldo       := 0                                                as numeric
	Local   _aRet         := {}                                               as array
	Local   _aParc        := {}                                               as array
	Local   _cListLocal   := AllTrim(SuperGetMV( "CMV_PEC050"  ,,"" ))        as character //Armazens de processamento da onda
	Local   _aArmazem 	  := StrToArray(_cListLocal,";")                      as array
	Local   cWhereOrc     := ""                                               as character
	Local   cArmSAldo     := ""                                               as character
	Local   nLoc          := 0                                                as numeric

	Private _aSubsit      := {}
	Private _aSimilar     := {}

	Default _nLimDesc := 0

	cWhereOrc := "% VS3.VS3_NUMORC = '" + _cNumOrc + "' %"

Begin Sequence
	_cConectWis := "%"+_cConectWis+"%"
	_cCdEmpWIS 	:= "%"+_cCdEmpWIS+"%"

	//--PRODUTOS COM SALDO EM CODIGOS ALTERNATIVOS(IT.REL/SUBST/CORRELATO) + CONSULTA WIS		
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT DISTINCT 
			VS3.VS3_NUMORC 
		, 	VS3.VS3_CODITE 
		, 	VS3.VS3_GRUITE 
		, 	VS3.VS3_LOCAL 
		, 	VS3.VS3_CODTES 
		, 	VS3.VS3_QTDITE  AS  QTDE_TOTAL 
		, 	VS3.VS3_SEQUEN 
		,   VS3.VS3_VALTOT
		, 	SB1.B1_MSBLQL
		, 	SB1.B1_XNUMINM 
		, 	SB1.B1_XVLDINM 
		, 	AVG(NVL((SB2.B2_QATU - SB2.B2_RESERVA - SB2.B2_QACLASS),0)) AS SLD_VS3
		,	AVG(COALESCE(VS3.R_E_C_N_O_,0)) NREGVS3 	
		,   MAX(SB2.B2_DTINV) DATAINVENT
		FROM %Table:VS3% VS3
		LEFT  JOIN %Table:SB1% SB1
			ON SB1.B1_FILIAL 		= %xFilial:SB1%
			AND SB1.B1_COD 			= VS3.VS3_CODITE
			AND SB1.%notDel%
		LEFT  JOIN %Table:SB2% SB2 
			ON 	SB2.B2_FILIAL		= %xFilial:SB2%	
			AND SB2.B2_COD 			= VS3.VS3_CODITE 										
			AND SB2.B2_LOCAL 		= %Exp:_cArmazem%
			AND SB2.%notDel% 
		WHERE VS3.VS3_FILIAL 		= %xFilial:VS3%
			AND %Exp:cWhereOrc%
			AND VS3.%notDel%
		GROUP BY  VS3.VS3_NUMORC 
				, VS3.VS3_CODITE 
				, VS3.VS3_GRUITE 
				, VS3.VS3_LOCAL 
				, VS3.VS3_CODTES 
				, VS3.VS3_QTDITE   
				, VS3.VS3_SEQUEN 
				, SB1.B1_MSBLQL
				, SB1.B1_XNUMINM 
				, SB1.B1_XVLDINM 
				, VS3.VS3_VALTOT
		ORDER BY VS3.VS3_NUMORC, VS3.VS3_SEQUEN
	EndSql
//	TCSetField(_cAliasPesq,'VS3_CODITE','C',TamSx3("B2_COD")[1],0)

	_lSepara	:= .F.  //indica se tera algum item que sera separado
	_aBackOrder := {}

 	If (_cAliasPesq)->(Eof())  
		_lRet := .F.
		aAdd(_aMensAglu,"orcamento nao possui itens localizados !")
		Break	
	Endif
	//Carrega Objeto para calculo PEC

	(_cAliasPesq)->(DBGoTop())

	While (_cAliasPesq)->(!Eof())
		//Ajustar tamanho codigo produto
		//_cArmazem	:= (_cAliasPesq)->VS3_LOCAL
		_cCodProd 	:= AllTrim((_cAliasPesq)->VS3_CODITE)
		_cGrupo		:= (_cAliasPesq)->VS3_GRUITE
		
		_aRet := {} 
		//Conforme solicitacao JC e Fabio caso nao tenha TES Abortar o orcamento inteiro
		If 	Empty((_cAliasPesq)->VS3_CODTES)
			aAdd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" com TES nao informado no item do orcamento !")
			_lSepara	:= .F.  //indica se tera algum item que sera separado
			_aBackOrder  := {}
			Break	
		Endif

		If _cLocal $ "02"
			nLoc := aScan(aVS1Status, {|x| x[1] == VS1->VS1_NUMORC } )
			If nLoc > 0
				nLoc := aScan(aVS1Status[nLoc, 3], {|x| x[1] == _cCodProd} )
				If nLoc = 0
					(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
					Loop				
				EndIf
			EndIf
		EndIf

		//Nao deixar com armazem em branco	
		If Empty((_cAliasPesq)->VS3_LOCAL)
			aAdd(_aMensAglu,"Armazem do Produto "+ AllTrim(_cCodProd) +" nao informado no item do orcamento !")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
							_cCodProd,;
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;  					//_Lxbo
							.T. })  					//_lZera
   			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		Endif

		If !Empty(_cProduto) .and. _cProduto <> _cCodProd
			aAdd(_aMensAglu,"O Produto " + AllTrim(_cCodProd) + " nao foi informado nos parametros!")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
							_cCodProd,;
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;  					//_Lxbo
							.T. })  					//_lZera
   			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		Endif

		//Verificar se esta bloqueado
		//Tratamento de trasferencia para FDR por tipo de pedido DAC 08/02/2023
		If (_cAliasPesq)->B1_MSBLQL == "1"  
			aAdd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" bloqueado nao sera permitido faturar !")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
			 				_cCodProd,; 
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;							//_Lxbo 
							.T. })							//_lZera	
	   		(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf		

		//Validar Inmetro
		//GAP_PECCD01 - Controle de Validade de Produtos com Inm V1.
		//ja esta posicionado no SB1 
		If !Empty((_cAliasPesq)->B1_XNUMINM) .And. (_cAliasPesq)->B1_XVLDINM < DtOS(DATE())
			aAdd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" nao permitido faturar, restricao INMETRO !")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
			 				_cCodProd,; 
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;							//_Lxbo 
							.T. })							//_lZera	
   			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf

		//Caso o saldo tenha sido encontrado no produto devo validar pelo Sistema 
		//no caso
		//GAP098 | Desmembrar itens bloqueados por inventario
		//Verificar se esta em inventario DAC 07/11/2023
		If !Empty((_cAliasPesq)->DATAINVENT)  
			Aadd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" bloqueado para inventario "+(_cAliasPesq)->DATAINVENT+" ! ZPECF008")
			Aadd(_aBak,{(	_cAliasPesq)->NREGVS3,;
				 			_cCodProd,; 
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;							//_Lxbo 
							.T. })							//_lZera	
	   		(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf		

		_nSaldoSB2 := 0
		If (_cAliasPesq)->SLD_VS3 > 0 
			//GAP098 | Desmembrar itens bloqueados por inventario - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 08/11/2023
			_oSaldoPec:CarregaCAOAPEC(_cCodProd, _cArmazem, _cGrupo, _cMarca, /*nSaldoSB2*/)

			//ocorreu problemas no calculo
			If Len(_oSaldoPec:_aError) > 0  
				For _nPos := 1 To Len(_oSaldoPec:_aError)
					aAdd(_aMensAglu,_oSaldoPec:_aError[_nPos])
				Next
				aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
			 					_cCodProd,; 
								(_cAliasPesq)->QTDE_TOTAL,;
								_aMensAglu[Len(_aMensAglu)],; 
								.T. ,;							//_Lxbo 
								.T. })							//_lZera	
				(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
				Loop
			EndIf
			_nSaldoSB2 := _oSaldoPec:_nSaldoPEC
		EndIf
		//Avaliar e tratar item parcial quando for parcial deverautilizar o saldo do B2 e o restante deveragerar separacao via Bakorder
		If (_cAliasPesq)->QTDE_TOTAL <= _nSaldoSB2  //possui saldo posso processar
			//1 item substituto
			//MV_MIL0095 -- Fase de ConferEncia e Separacao Personalizada      = 4
			// nao verificar substituto para Subaro quando existe saldo  //DAC 02/03/2022
			_lSepara := .T.   //ja indico que existira separacao
			//no caso de nao estar no parametro posso passar para proximo registro
			If !Empty(_cValidItSubs) .and. VS1->VS1_XMARCA $ _cValidItSubs  //alterado para parametro conforme solicitacao JC 19/05/2022 DAC
				(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
				Loop
			EndIf
			//Verifica se tem item substituto
			_nQtdeItem := (_cAliasPesq)->QTDE_TOTAL
			aAdd(_aMensAglu,"Existe saldo no item principal, procurar item Substitutos para o produto " +AllTrim(_cCodProd)+ " armazem "+_cArmazem+"+ verificar se existe saldo produtos antigos !")	
			_lRet := ZPECF08SUB( _cNumOrc, _cGrupo, _cCodProd, _cArmazem, @_nQtdeItem, _cMarca )
			//Caso seja feito parcial informar
			If _lRet .and. _nQtdeItem <> (_cAliasPesq)->QTDE_TOTAL
				aAdd(_aMensAglu,"Feita Sustituicao "+If(_nQtdeItem > 0," parcial","")+ "do item principal, por item Substitutos para o produto " +AllTrim(_cCodProd)+ " armazem "+_cArmazem+" nao possui saldo total no substituto ! ")	
			EndIf

			_cClienteBC += "'" + VS1->VS1_CLIFAT + VS1->VS1_NUMORC + "',"

			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		Endif

		//Verificar utilizacao do parcial
		aAdd(_aMensAglu,"Produto "+AllTrim(_cCodProd)+" armazem "+_cArmazem+" nao possui saldo suficiente para faturamento, saldo atual " +AllTrim(Transform(_nSaldoSB2,"@E 999,999.999")))	
		 _nQtdeParc := 0  
		 _nQtdePrd  := 0
		 _lParcial	:= .F.
 		//Caso nao possua quantidade suficiente  tenho que avaliar parcial
		If (_cAliasPesq)->QTDE_TOTAL > _nSaldoSB2 .and.  _nSaldoSB2 > 0
			_nQtdeItem := (_cAliasPesq)->QTDE_TOTAL - _nSaldoSB2
			//quando possui saldo e o mesmo nao atende total montar parcial para este saldo
			_nQtdePrd  := (_cAliasPesq)->QTDE_TOTAL- _nQtdeItem
			_nQtdeParc := _nQtdePrd   //(_cAliasPesq)->QTDE_TOTAL
			//ja ajusto com a quantidade parcial pois caso  nao faca nao ira faturar esta quantidade, o restante devraser avaliado e ou gerar backorder DAC 02/05/08
			If !ALTERAITParcial( (_cAliasPesq)->NREGVS3, _cNumOrc, _cGrupo, _cCodProd, _cArmazem, _cCodProd, _cGrupo, _nQtdePrd, _nQtdePrd, _nSaldoSB2, "0" ,,@_nSaldo)
				_lSepara := .F.
				nLoc := aScan(aVS1Status, {|x| x[1] == VS1->VS1_NUMORC } )
				If nLoc > 0
					aAdd(aVS1Status[nLoc, 3], {_cCodProd, _nQtdeItem})
				EndIf
				Break
			EndIf	
			_lParcial 	:= .T.  //indica que usou parcial
			_lSepara 	:= .T.
		Else
			_nQtdeItem := (_cAliasPesq)->QTDE_TOTAL
		EndIf

		nLoc := aScan(aVS1Status, {|x| x[1] == VS1->VS1_NUMORC } )
		If nLoc > 0
			aAdd(aVS1Status[nLoc, 3], {_cCodProd, _nQtdeItem})
		EndIf

		//Apos continuar avaliando
		//analisar possibilidades de utilizar outros produtos
		//1 item substituto
		//MV_MIL0095 -- Fase de ConferEncia e Separacao Personalizada      = 4
		//Verificar pelo padrao existem regras que verificam produtos com situacoes diferentes exemplo similar DAC 01/12/2022
		_lRet := ZPECF08SUB( _cNumOrc, _cGrupo, _cCodProd, _cArmazem, @_nQtdeItem, _cMarca )
		//Caso consegui completar orcamento posso sair
		If _lRet .and. _nQtdeItem <= 0
			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			_lSepara := .T.   
			Loop
		Endif		

		//2- item similar
		_lRet := ZPECF08SIM( _cNumOrc, _cGrupo, _cCodProd, _cArmazem, @_nQtdeItem, _cMarca  )
		//Caso consegui completar orcamento posso sair
		If _lRet .and. _nQtdeItem <= 0  
			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			_lSepara := .T.   
			Loop
		Endif		
		/* conforme Ze nao vai entrar num primeiro momento
		Ze solicitou validacao do KIT 03/02/2022 DAC */
		_lRet := ZPECF08KIT( _cNumOrc, _cGrupo, _cCodProd, _cArmazem, @_nQtdeItem, (_cAliasPesq)->NREGVS3, _lParcial, _cMarca )
		//Caso consegui completar orcamento posso sair
		If _lRet .and. _nQtdeItem <= 0   //kit tem que ser tratado diferente na questao quantidade se retornar verdadeiro a quantidade do produto original ja foi zerada na funcionalidade
			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			_lSepara := .T.   
			Loop
		EndIf

		If _nQtdePrd > 0  //significa que utilizou parcial nao podendo zerar
			_lZera := .F.
		Else
			_lZera := .T.
		Endif	 

		aAdd(_aParc, {(_cAliasPesq)->NREGVS3, _cCodProd, _nQtdeItem, _aMensAglu, .T., .T.})  //adiciona para gerar backorder caso nao consiga separar

		cArmSAldo := (_cAliasPesq)->VS3_LOCAL
		For _nI := 1 To Len(_aArmazem)
			If AllTrim((_cAliasPesq)->VS3_LOCAL) == _aArmazem[_nI]
				Loop
			Endif

			SB2->(DBSetOrder(1))  //B2_FILIAL+B2_COD+B2_LOCAL
			SB2->(MsSeek(FwXFilial("SB2")+_cProduto))


			_nSaldoSB2 := SB2->(SaldoSB2())

			_oSaldoPec:CarregaCAOAPEC(_cCodProd, _aArmazem[_nI], (_cAliasPesq)->VS3_GRUITE, _cMarca, _nSaldoSB2)
			If Len(_oSaldoPec:_aError) > 0  //ocorreu problemas no calculo
				Loop
			Endif	
			_nSaldoSB2 := _oSaldoPec:_nSaldoPEC			

			If _nSaldoSB2 > 0
				cArmSAldo := _aArmazem[_nI]	
				Exit
			EndIf
		Next

		If cArmSAldo == (_cAliasPesq)->VS3_LOCAL
			_lSepara := .F.
		Else
			_lSepara := .T.
		EndIf

		_cObs     := If(Len(_aBak) > 0,"","Nao possui Saldo total conforme parametrizacao armazem "+_cArmazem) 
		_nLimDesc := (_cAliasPesq)->VS3_VALTOT
		aAdd(_aBak, {;	
						(_cAliasPesq)->NREGVS3,;
						_cCodProd             ,; 
						_nQtdeItem            ,; 
						_cObs                 ,;
						.T.                   ,;
						_lZera                ,;
						cArmSAldo              ;             
						};
		)
	   (_cAliasPesq)->(DbSkip())
	Enddo

End Sequence
//no caso que conseguiu passar um item posso fazer backorder, caso nao, nao gerar backorder.
If _lSepara .and. Len(_aBak) > 0
	For _nPos := 1 To Len(_aBak)
		aAdd(_aBackOrder,_aBak[_nPos])
	Next	
EndIf

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return _lSepara

/*/{Protheus.doc} fMontaSQL
Cria o criterio da forma correta para pesquisa na query
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 21/07/2026
@param cAlias, character, Nome da tabela a ser utilizada na pesquisa
@param cCampo, character, Nome do campo a ser utilizado na pesquisa
@param cValor1, character, Valor inicial para a pesquisa
@param cValor2, character, Valor final para a pesquisa
@return character, SQL query string
/*/
Static Function fMontaSQL(cAlias as character, cCampo as character, cValor1 as character, cValor2 as character) as character

	Local cSQL         := "" as character
	Local cFieldFilter := IIF(!Empty(cAlias), " AND " + cAlias + "." + cCampo, "")

	If !Empty(cValor1) .and. !Empty(cValor2)
		If cValor1 = cValor2
			cSQL := cFieldFilter + " = '" + PadR(cValor1, TamSX3(cCampo)[1]) + "' " + CRLF
		Else
			cSQL := cFieldFilter + " BETWEEN '" + PadR(cValor1, TamSX3(cCampo)[1]) + "' AND '" + PadR(cValor2, TamSX3(cCampo)[1]) + "' " + CRLF
		EndIf
	ElseIf !Empty(cValor1) .and. Empty(cValor2)
		cSQL := cFieldFilter + " >= '" + PadR(cValor1, TamSX3(cCampo)[1]) + "' " + CRLF
	ElseIf !Empty(cValor2) .and. cValor2 = Replicate("Z", Len(cValor2))
		cSQL := ""
	ElseIf Empty(cValor1) .and. !Empty(cValor2)
		cSQL := cFieldFilter + " <= '" + PadR(cValor2, TamSX3(cCampo)[1]) + "' " + CRLF
	Endif

Return(cSQL)

/*/{Protheus.doc} ZPECF008
Responsavel por pesquisar item substituto
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@param 		cNumOrc, character, Numero do orcamento 
			cGrupo, character, Grupo de produto
			cCodItem, character, Codigo produto
			cLocal, character, Armazem
			nQtdeItem, numeric, Qtde de item a ser processada
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@obs 		NAO ESTOU UTILIZANDO Item Substituto (VB1) ESTOU UTILIZANDO VE9 ESTA ERRADO ? - menu cadastro/itens alternativos mas o odigo do principal esta livre
			verificar a utilizacao do VB1 e nao VE9 seria somente a inforacao que utilizou o codigo alternativo ?
			O CORRETO E UTILIZAR A TABELA VE9 ALINHADO COM ZE SIGAPEC
@menu       Nao Informado
@return		logical, Verdadeiro ou falso
/*/
Static Function	ZPECF08SUB(_cNumOrc, _cGrupo, _cCodItem, _cLocal, _nQtdeItem, _cMarca)
	Local _lRet			:= .F.        as logical
	Local _nQtdeAnt		:= _nQtdeItem as numeric
	Local _nSaldoSB2    := 0          as numeric
	Local _aItemRelac	:= {}         as array
	Local _cCodSubst    := ""         as character
	Local _cGrupoSubst  := ""         as character
	Local _nQtdePrd     := 0          as numeric
	Local _nPos         := 0          as numeric
	Local _nCount       := 0          as numeric
	Local _cItemAux     := ""         as character

	//Local _lSaldoItSubs	:= GetNewPar("MV_CHKQSUB","N") == "S"  //indica se verifica saldo do SB2 para dar continuidade no processamento

	Begin Sequence
		oZPEC08Peca:SetGrupo(_cGrupo)
		oZPEC08Peca:SetCodigo(_cCodItem)
		_aItemRelac := oZPEC08Peca:ItensSubstituidos()
		aSort(_aItemRelac,,,{|x,y| x[7] > y[7]})
		If Len(_aItemRelac) == 0 .or. Empty(AllTrim(_aItemRelac[1,2]))
			aAdd(_aMensAglu,"Nao existe item Substitutos para o produto " +AllTrim(_cCodItem))	
			Break	
		Endif
		_aSubsit := aClone(_aItemRelac)
		For _nPos := 1 To Len(_aItemRelac)
			_cGrupoSubst	:= _aItemRelac[_nPos,1]
			_cCodSubst 		:= _aItemRelac[_nPos,2]//AllTrim(_aItemRelac[_nPos,2])
			_nSaldoSB2 		:= _aItemRelac[_nPos,7]
			
			if alltrim(_cCodSubst) $ _cItemAux
				Loop
			Else
				_cItemAux += alltrim(_cCodSubst) +"|"
			endIf
			
			//GAP098 | Desmembrar itens bloqueados por inventario - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 08/11/2023
			//Calcular o Saldo
			_oSaldoPec:CarregaCAOAPEC(_cCodSubst, _cLocal, _cGrupoSubst, _cMarca, _nSaldoSB2)
			If Len(_oSaldoPec:_aError) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"Nao existe saldo do item Substituto " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodItem))	
				For _nCount := 1 To Len(_oSaldoPec:_aError)
					aAdd(_aMensAglu, _oSaldoPec:_aError[_nCount])
				Next _nCount
				Break 
			Endif	
			
			_nSaldoSB2 := _oSaldoPec:_nSaldoPEC
			
			//Caso esteja zerado
			If _nSaldoSB2 <= 0
				aAdd(_aMensAglu,"Nao existe saldo do item Substituto " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodItem))	
				Loop  //Pode existir outros itens	
			EndIf
			
			//Atualizo a quantidade que irei utilizar
			If _nSaldoSB2 >= _nQtdeItem
				_nQtdePrd := _nQtdeItem
			Else		
				_nQtdePrd :=  _nSaldoSB2
			EndIf	
			
			If !ZPECF08PARC( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, @_nQtdeItem, _nQtdePrd, _nSaldoSB2, "1" )
				aAdd(_aMensAglu,"Nao foi possivel montar PARCIAL doProduto "+AllTrim(_cCodItem))	
				Break
			EndIf		

			If Len(_oSaldoPec:_aMsg) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"Utilizado saldo do item Substituto " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodItem))	
			
				For _nCount := 1 To Len(_oSaldoPec:_aMsg)
					aAdd(_aMensAglu, _oSaldoPec:_aMsg[_nCount])
				Next _nCount
			Endif	
			
			If _nQtdeItem <= 0
				Exit
			EndIf		
		Next _nPos
		
		If _nQtdeAnt <> _nQtdeItem  //no caso gravou movimentos
			_lRet := .T.
		EndIf
	End Sequence
Return _lRet

/*/{Protheus.doc} ZPECF008
Responsavel por pesquisar item Similar
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@param 		cNumOrc, character, Numero do orcamento 
			cGrupo, character, Grupo de produto
			cCodItem, character, Codigo produto
			cLocal, character, Armazem
			nQtdeItem, numeric, Qtde de item a ser processada
			cFormula, character, Formula para calculo de tabela
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@return		logical, Verdadeiro ou falso
/*/
Static Function ZPECF08SIM( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _nQtdeItem, _cMarca)
	Local _lRet 	    := .F.        as logical
	Local _nQtdeAnt     := _nQtdeItem as numeric
	Local _aItemSim     := {}         as array
	Local _nPos         := 0          as numeric
	Local _cCodSimilar  := ""         as character
	Local _cGrupoSubst  := ""         as character
	Local _nSaldoSB2    := 0          as numeric
	Local _nCount       := 0          as numeric
	Local _nQtdePrd     := 0          as numeric
	//Local _lSaldoItSubs	:= GetNewPar("MV_CHKQSUB","N") == "S"  //indica se verifica saldo do SB2 para dar continuidade no processamento

	Begin Sequence
		oZPEC08Peca:SetGrupo(_cGrupo)
		oZPEC08Peca:SetCodigo(_cCodItem)
		_aItemSim := oZPEC08Peca:ItensRelacionados()
		//aAuxAtu := oZPEC08Peca:EstqSaldo(,.t.,.t.)
		aSort(_aItemSim,,,{|x,y| x[4] > y[4]})
 		If Len(_aItemSim) == 0 .or. Empty(AllTrim(_aItemSim[1,2]))
			aAdd(_aMensAglu,"Nao existe item Similar para o produto " +AllTrim(_cCodItem))	
			Break	
		Endif
		
		For _nPos := 1 To Len(_aItemSim)
			_cGrupoSubst	:= _aItemSim[_nPos,1]
			_cCodSimilar	:= _aItemSim[_nPos,2]//AllTrim(_aItemSim[_nPos,2])
			_nSaldoSB2 		:= _aItemSim[_nPos,4] //SB2->(SaldoSB2())
			// Validacao pois o Item Similar tambem pode estar cadastrado como Substituto e provocando movimentacao de quantidade maior do que necessario.
			if Ascan(_aSubsit,{|x| x[2] == _aItemSim[_nPos,2]}) <> 0
				Aadd(_aMensAglu,"O item Similar " +AllTrim(_cCodSimilar)+ " ja utilizado como Substituto")	
				loop
			endIf

			//GAP098 | Desmembrar itens bloqueados por inventario - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 08/11/2023
			//Calcular o Saldo
			_oSaldoPec:CarregaCAOAPEC(_cCodSimilar, _cLocal, _cGrupoSubst, _cMarca, _nSaldoSB2)
			If Len(_oSaldoPec:_aError) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"Nao existe saldo do item Similar " +AllTrim(_cCodSimilar)+ " para o produto " +AllTrim(_cCodItem))	
				For _nCount := 1 To Len(_oSaldoPec:_aError)
					aAdd(_aMensAglu, _oSaldoPec:_aError[_nCount])
				Next _nCount
				Break
				//Loop 
			Endif	

			_nSaldoSB2 := _oSaldoPec:_nSaldoPEC
			//Caso esteja zerado
			If _nSaldoSB2 <= 0
				aAdd(_aMensAglu,"Nao existe saldo do item Similar " +AllTrim(_cCodSimilar)+ " para o produto " +AllTrim(_cCodItem))	
				Loop	
			EndIf

			//Atualizo a quantidade que irei utilizar
			If _nSaldoSB2 >= _nQtdeItem
				_nQtdePrd := _nQtdeItem
			Else		
				_nQtdePrd := _nSaldoSB2
			EndIf	

			//Gravar o saldo existente em novo registro
			If !ZPECF08PARC( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSimilar, _cGrupoSubst, @_nQtdeItem, _nQtdePrd, _nSaldoSB2, "2" )
				aAdd(_aMensAglu,"Nao foi possivel montar PARCIAL do Produto "+AllTrim(_cCodItem))	
				Break
			EndIf
			//Se zerou e por que conseguiu atingir todos os produtos
			//VERIFICAR POSTERIORMENTE SE IRA PODER SER COM PARCIAL CASO SEJA AI TEM QUE RETORNAR VERDADEIRO E MONTAR OUTRO OR?AMENTO COM A QUANTIDADE FALTANTE
			If Len(_oSaldoPec:_aMsg) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"Utilizado saldo do item Similar " +AllTrim(_cCodSimilar)+ " para o produto " +AllTrim(_cCodItem))	
				For _nCount := 1 To Len(_oSaldoPec:_aMsg)
					aAdd(_aMensAglu, _oSaldoPec:_aMsg[_nCount])
				Next _nCount
			Endif	

			If _nQtdeItem <= 0
				Exit
			EndIf		
		Next

		If _nQtdeAnt <> _nQtdeItem  //no caso gravou movimentos
			_lRet := .T.
		EndIf
	End Sequence
Return _lRet


/*/{Protheus.doc} ZPECF08KIT
Responsavel por pesquisar e verificar se existe KIT disponivel
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@param 		cNumOrc, character, Numero do orcamento 
			cGrupo, character, Grupo de produto
			cCodItem, character, Codigo produto
			cLocal, character, Armazem
			nQtdeItem, numeric, Qtde de item a ser processada
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@return		logical, Verdadeiro ou falso
@history    06/07/2022, DAC, JC solicitou alterar o tipo VEH_TIPO = 2 para VEH_TIPO = 1
			21/07/2022, DAC, Alteracao na selecao do KIT ira verificar VEH_TIPO 1 e 2, onde 1 = MANDAtarIO e 2 = CORRELATO
/*/
Static Function ZPECF08KIT( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _nQtdeItem, _nRegVS3, _lParcial, _cMarca  )
	//Local aRet := OFIOC040(_cGrupo,AllTrim(_cCodItem)+"KIT")
	Local _cCodKit 		:= AllTrim(_cCodItem) as character //codigo do kit = codigo do produto
	Local _cGrupoKit	:= _cGrupo            as character //grupo do kit = grupo do produto
	Local _cTipo		:= ""                as character //tipo VEH
	Local _cWhere		:= ""                as character
	Local _cAliasPesq	:= GetNextAlias()    as character
	Local _lRet 		:= .T.               as logical
	Local _aKit			:= {}                as array
	Local _aBak			:= {}                as array
	Local _aRet         := {}                as array

	Default _nRegVS3	:= 0

	Begin Sequence

		If _nRegVS3 == 0
			aAdd(_aMensAglu,"Problemas nas referencias para gravar itens para o kit  comunicar ADM SISTEMAS !")	
			_lRet := .F.
			Break	
		EndIf

		_cWhere := ""
		If VEH->(FieldPos("VEH_MSBLQL")) > 0
			_cWhere +=   " AND VEH.VEH_MSBLQL <> '1' "
		Endif

		If !Empty(_cTipo)
			_cWhere +=   " AND VEH.VEH_TIPO = '"+_cTipo+"'"
		Endif

		_cWhere := "%"+_cWhere+"%"

		BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
			SELECT 	ISNULL(VEH.R_E_C_N_O_,0) NREGVEH,
					VEH.VEH_TIPO
			FROM  	%Table:VEH% VEH
			WHERE 	VEH.VEH_FILIAL 	= %xFilial:VEH%
				AND VEH.VEH_GRUKIT 	= %Exp:_cGrupoKit%
				AND VEH.VEH_CODKIT	= %Exp:_cCodKit%
				AND VEH.%notDel%
				%Exp:_cWhere%
			ORDER BY VEH.VEH_TIPO	
		EndSql
	//			AND (VEH.VEH_TIPO	= '1' OR VEH.VEH_TIPO	= '2')

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->NREGVEH == 0
			aAdd(_aMensAglu,"Nao existe kit para o produto " +AllTrim(_cCodItem))	
			_lRet := .F.
			Break	
		EndIf	   

		//Verificar os itens dos KITs para saber se tem algun zerado caso tenha nao ira utilizar o kit
		While (_cAliasPesq)->(!Eof())
			_cTipo 	:= (_cAliasPesq)->VEH_TIPO	
			While (_cAliasPesq)->(!Eof()) .and. _cTipo == (_cAliasPesq)->VEH_TIPO
				VEH->(DbGoto((_cAliasPesq)->NREGVEH))	
				_cGrupoKit 	:= VEH->VEH_GRUKIT
				_cCodKit	:= VEH->VEH_CODKIT
				_aKit  	:= {}
				_aBak	:= {}
				_aRet 	:= ZPECF8KITAvalia(_cTipo, _cNumOrc, _nQtdeItem, _cGrupoKit, _cCodKit, _cCodItem, _cLocal, _nRegVS3, _cMarca, _cGrupo)
				
				If Len(_aRet) == 0 .or. Len(_aRet[1]) == 0  //sempre tem que ter um KIT
					_lRet := .F.
					Break	
				EndIf
				
				If Len(_aRet[1]) > 0
					_aKit :=  Aclone(_aRet[1])
					
					//Guardo os registros que gerarao Backorder dos KITs
					If Len(_aRet[2]) > 0
						_aBak :=  Aclone(_aRet[2])
					Endif	
					
					//Processar KIT gravarano orc original os KITs Encontrados
					If !ZPECF8KITProcessa(_aKit, _nQtdeItem, _nRegVS3, _lParcial)
						_lRet := .F.
						Break	
					EndIf
					
					If Len(_aBak) > 0 .and. !ZPECF8KITBakOrder( _aBak, _nRegVS3 )		
						_lRet := .F.
						Break	
					EndIf
				EndIf
				
				//Se processou o kit posso sair
				If Len(_aKit) > 0
					Break
				EndIf
				
				(_cAliasPesq)->(DbSkip())
			EndDo
		EndDo
	End Sequence


	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif 
Return _lRet

//Avaliar itens do KIT
Static Function	ZPECF8KITAvalia(_cTipo, _cNumOrc, _nQtdeItem, _cGrupoKit, _cCodKit, _cCodItem, _cLocal, _nRegVS3, _cMarca,_cGrupo)
	Local _lRet			:= .T.            as logical
	Local _cAliasPesq	:= GetNextAlias() as character
	Local _aKit			:= {}             as array
	Local _aBak			:= {}             as array
	Local _cCodSubst    := ""             as character
	Local _cGrupoSubst  := ""             as character
	Local _nSaldoSB2    := 0              as numeric
	Local _nQtdePrd     := 0              as numeric
	Local _nQtde        := 0              as numeric
	Local _nCount       := 0              as numeric

	Default _nRegVS3 	:= 0

	Begin Sequence
		If _nRegVS3 == 0
			aAdd(_aMensAglu,"KIT - Problemas nas referencias para gravar itens para o kit  comunicar ADM SISTEMAS !")	
			_lRet := .F.
			Break	
		EndIf

		If _nQtdeItem == 0
			Break
		EndIf

		BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
			SELECT 	ISNULL(VE8.R_E_C_N_O_,0) NREGVE8
			FROM %Table:VE8% VE8	
			WHERE 	VE8.VE8_FILIAL 	= %XFilial:VE8%
				AND VE8.VE8_GRUKIT	= %Exp:_cGrupoKit% 
				AND VE8.VE8_CODKIT	= %Exp:_cCodKit%
				AND VE8.%notDel%
			ORDER BY VE8.VE8_TIPO	
		EndSql

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->NREGVE8 == 0
			aAdd(_aMensAglu,"KIT - Nao existe itens para o kit "+_cGrupoKit+"-"+_cCodKit+" para o produto " +AllTrim(_cCodItem))	
			_lRet := .F.
			Break	
		EndIf	   

		VS3->(DbGoto(_nRegVS3))
		While (_cAliasPesq)->(!Eof())
			VE8->(DbGoto((_cAliasPesq)->NREGVE8))
			//Verificar o Saldo do item substituto
			_cCodSubst 		:= AllTrim(VE8->VE8_CODITE)
			_cGrupoSubst	:= VE8->VE8_GRUITE

			If Len(_cCodSubst) > Len(SB2->B2_COD)
				_cCodSubst := SubsTr(_cCodSubst ,1,Len(SB2->B2_COD))
			ElseIf Len(_cCodSubst) < Len(SB2->B2_COD)
				_cCodSubst := _cCodSubst+Space( Len(SB2->B2_COD)- Len(_cCodSubst))
			EndIf

			SB2->(DbSetOrder(1))  //B2_FILIAL+B2_COD+B2_LOCAL
			If !SB2->(MsSeek(XFilial("SB2")+_cCodSubst+_cLocal))
				aAdd(_aMensAglu,"KIT - Nao existe cadastro do item KIT " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodKit)+" armazem "+_cLocal + "(SB2)")	
				//Caso seja mandatorio e nao tenha saldo nenhum abortar
				If VE8->VE8_TIPO == "1" 	
					_aKit := {}
					Break
				Endif	

				(_cAliasPesq)->(DbSkip())
				Loop
			EndIf	   

			//Calcular o Saldo
			_nSaldoSB2 := SB2->(SaldoSB2())

			_oSaldoPec:CarregaCAOAPEC(_cCodSubst, _cLocal, _cGrupoSubst, _cMarca, _nSaldoSB2)
			If Len(_oSaldoPec:_aError) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"KIT - Nao existe saldo do item KIT " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodKit)+" armazem "+_cLocal)	
				For _nCount := 1 To Len(_oSaldoPec:_aError)
					aAdd(_aMensAglu, _oSaldoPec:_aError[_nCount])
				Next _nCount
			Endif	

			_nSaldoSB2 := _oSaldoPec:_nSaldoPEC

			//como e KIT tenho que multiplicar pela quantidade
			_nQtdePrd := _nQtdeItem * VE8->VE8_QTDADE  //verificar se a conta sera realizada deste jeito ESTA CORRETO
			//Verifico se o tipo do KIT VEH for "2=KIT" e nao tiver saldo nao posso utilizar
			If _cTipo == "2" .and. (_nSaldoSB2 <= 0 .or. _nSaldoSB2 < _nQtdePrd ) //KIT
				aAdd(_aMensAglu,"KIT - Item " +AllTrim(_cCodSubst)+ " para o KIT " +AllTrim(_cCodKit)+" pertencente ao tipo 2=KIT nao posui saldo suficiente, por este motivo nao sera utilizado KIT !")	
				_aKit := {}
				Break	
			EndIf

			//Caso seja mandatorio e nao tenha saldo nenhum abortar
			//itens mandatorios nao permitem que envio demais itens do produto
			If VE8->VE8_TIPO == "1" .and. (_nSaldoSB2 <= 0 .or. _nSaldoSB2 < _nQtdePrd ) //Mandatorio se o saldo e menor nao utilizar VE8_TIPO = 1 MANDAtarIO
				Aadd(_aMensAglu,"KIT - Item " +AllTrim(_cCodSubst)+ " para o KIT " +AllTrim(_cCodKit)+" e mandatorio e nao possue saldo suficiente, por este motivo nao sera utilizado KIT !")	
				_aKit := {}
				Break	
			EndIF

			If _nSaldoSB2 <= 0
				Aadd(_aMensAglu,"KIT - Nao existe saldo do item " +AllTrim(_cCodSubst)+ " para o produto KIT " +AllTrim(_cCodKit)+" tipo "+_cTipo)	
				//Aadd(_aBak,{(_cAliasPesq)->NREGVE8,_nQtdePrd})  //Deveragerar backorder caso algum atenda	
				_nQtde 		:= _nQtdePrd   			//diferen?a para backorder
				_nQtdePrd	:= _nSaldoSB2
				aAdd(_aBak,{ 	_cTipo,;			//01- Tipo VEH
								_cGrupoSubst,;		//02- Grupo do KIT a ser utilizado
								_cCodSubst,; 		//03- Cod produto do KIT a ser utilizado
								_nQtde,;			//04- Quantidade do KIT que sera usada para BakOrder
								_nQtdePrd,; 		//05- Valor real utilizado pelo KIT que ja possui saldo
								_cNumOrc,;			//06- Numero do orcamento
								_cGrupo,; 			//07- Grupo produto solicitado no orcamento original
								_cCodItem,;			//08- Codigo do item solicitdo no orcamento original
								_nQtdeItem,;		//09- Qtde do item solicitada no orcamento original
								VE8->VE8_TIPO})		//10 - VS3_PECKIT 0=Nao;1=Mandatorio;2=Correlato 
				(_cAliasPesq)->(DbSkip())
				Loop
			EndIf

			//Atualizo a quantidade que irei utilizar
			If _nSaldoSB2 < _nQtdePrd
				aAdd(_aMensAglu,"KIT - Saldo " +AllTrim(Str(_nSaldoSB2))+ " do item " +AllTrim(_cCodSubst)+ " para o produto KIT " +AllTrim(_cCodKit)+ " menor que a qtde de item necessaria " +AllTrim(Str(_nQtdePrd))+ " sera utilizado o saldo parcial!")	
				//Atendendo pelo KIT a quantidade a ser vista passa a ser do KIT e nao mais a quantidade do orcamento original
				_nQtde 		:= _nQtdePrd - _nSaldoSB2  //diferen?a para backorder
				_nQtdePrd	:= _nSaldoSB2
				aAdd(_aBak,{ 	_cTipo,;			//01- Tipo VEH
								_cGrupoSubst,;		//02- Grupo do KIT a ser utilizado
								_cCodSubst,; 		//03- Cod produto do KIT a ser utilizado
								_nQtde,;			//04- Quantidade do KIT que sera usada para BakOrder
								_nQtdePrd,; 		//05- Valor real utilizado pelo KIT que ja possui saldo
								_cNumOrc,;			//06- Numero do orcamento
								_cGrupo,; 			//07- Grupo produto solicitado no orcamento original
								_cCodItem,;			//08- Codigo do item solicitdo no orcamento original
								_nQtdeItem,; 		//09- Qtde do item solicitada no orcamento original
								VE8->VE8_TIPO})		//10 - VS3_PECKIT 0=Nao;1=Mandatorio;2=Correlato 
			EndIf	
			//Caso passe guardar no KIT
			aAdd(_aKit,{_cNumOrc,; 
						_cGrupoKit,;
						_cCodItem,;
						_cLocal,;
						_cCodSubst,;
						_cGrupoSubst,; 
						_nQtdePrd,; 
						_nSaldoSB2,;
						VE8->VE8_TIPO})		//09 - VS3_PECKIT 0=Nao;1=Mandatorio;2=Correlato 

			If Len(_oSaldoPec:_aMsg) > 0  //ocorreu problemas no calculo
				aAdd(_aMensAglu,"KIT - Utilizado saldo do item KIT " +AllTrim(_cCodSubst)+ " para o produto " +AllTrim(_cCodKit)+" armazem "+_cLocal)	
				For _nCount := 1 To Len(_oSaldoPec:_aMsg)
					aAdd(_aMensAglu, _oSaldoPec:_aMsg[_nCount])
				Next _nCount
			Endif	

			(_cAliasPesq)->(DbSkip())
		EndDo
	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif 
Return {_aKit, _aBak}

//Gravar KIT no parcial
Static Function ZPECF8KITProcessa(_aKit, _nQtdeItem, _nRegVS3, _lParcial)
	Local _lEncKit 	   := .F.  as logical //para nao encerrar / apagar registro original
	Local _lRet		   := .T.  as logical
	Local _nPos        := 0    as numeric
	Local _cNumOrc     := ""   as character
	Local _cGrupo      := ""   as character
	Local _cCodItem    := ""   as character
	Local _cLocal      := ""   as character
	Local _cCodSubst   := ""   as character
	Local _cGrupoSubst := ""   as character
	Local _nQtdePrd    := 0    as numeric
	Local _nSaldoSB2   := 0    as numeric
	Local _cPecKit     := ""   as character

	Default _nRegVS3	:= 0

	Begin Sequence
		If _nRegVS3 == 0
			aAdd(_aMensAglu,"KIT - Problemas nas referencias para gravar itens para o kit  comunicar ADM SISTEMAS !")	
			_lRet := .F.
			Break	
		EndIf

		VS3->(DbGoto(_nRegVS3))
		//Gravar os itens do processo
		For _nPos := 1 To Len(_aKit)
			_cNumOrc 	:= _aKit[_nPos,1]
			_cGrupo  	:= _aKit[_nPos,2] 
			_cCodItem   := _aKit[_nPos,3]
			_cLocal		:= _aKit[_nPos,4]
			_cCodSubst	:= _aKit[_nPos,5]
			_cGrupoSubst:= _aKit[_nPos,6]
			_nQtdePrd	:= _aKit[_nPos,7]
			_nSaldoSB2	:= _aKit[_nPos,8]
			//_lEncKit	:= If( Len(_aKit) == _nPos .and. !_lParcial, .T.,.F. )  //controlar quando encerra o processo 
			//quando e utilizado kit o produto principal nao sera parcial tera que ser apagado DAC 29/09/2022
			_lEncKit	:= If( Len(_aKit) == _nPos , .T.,.F. )  //controlar quando encerra o processo 
			If !ZPECF08PARC( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, @_nQtdeItem, _nQtdePrd, _nSaldoSB2, "3", _lEncKit, _cPecKit )
				aAdd(_aMensAglu,"KIT - Nao foi possivel montar PARCIAL do Produto "+AllTrim(_cCodItem))	
				_lRet := .F.
				Break
			Endif
		Next _nPos

	End Sequence
Return _lRet

//Gerar BakOrder dos KITs
/*
			aAdd(_aBak,{ 	_cTipo.;			//01- Tipo VEH
							VE8->VE8_GRUKIT,;	//02- Grupo do KIT a ser utilizado
							VE8->VE8_CODKIT.; 	//03- Cod produto do KIT a ser utilizado
							_nQtde,;			//04- Quantidade do KIT que sera usada para BakOrder
							_nQtdePrd,; 		//05- Valor real utilizado pelo KIT que ja possui saldo
							_cNumOrc,;			//06- Numero do orcamento
							_cGrupo,; 			//07- Grupo produto solicitado no orcamento original
							_cCodItem,;			//08- Codigo do item solicitdo no orcamento original
							_nQtdeItem })		//09- Qtde do item solicitada no orcamento original

*/
Static Function ZPECF8KITBakOrder( _aBak, _nRegVS3 )
	Local _lRet 	:= .T.                                as logical
	Local _lApagaIT	:= .F.                                as logical
	Local _lXBO		:= .T.                                as logical
	Local _aOrc		:= {}                                 as array
	Local _aItem	:= {}                                 as array
	Local _aObs		:= {}                                 as array
	Local _aObsVS3	:= {}                                 as array
	Local _cOrcNovo := VS1->(GetSXENum("VS1","VS1_NUMORC")) as character
	Local _cTpSub	:= "3"                                as character
	Local _nQtdeProd := 0                                  as numeric
	Local _cNumOrc   := ""                                 as character
	Local _cGrupo    := ""                                 as character
	Local _cCodItem  := ""                                 as character
	Local _nPos      := 0                                  as numeric
	Local _cTipo     := ""                                 as character
	Local _cGrupoKit := ""                                 as character
	Local _cCodKit   := ""                                 as character
	Local _nQtdeKitB := 0                                  as numeric
	Local _nQtdeKitR := 0                                  as numeric
	Local _cObs      := ""                                 as character

	Default _nRegVS3	:= 0

	Begin Sequence
		If _nRegVS3 == 0
			aAdd(_aMensAglu,"KIT - Problemas nas referencias para gravar itens para o kit  comunicar ADM SISTEMAS !")	
			_lRet := .F.
			Break	
		EndIf

		VS3->(DbGoto(_nRegVS3))

		//Gravar os itens do processo
		For _nPos := 1 To Len(_aBak)
			_aItem		:= Aclone({})
			_cTipo 		:= _aBak[_nPos,1]
			_cGrupoKit	:= _aBak[_nPos,2]
			_cCodKit	:= _aBak[_nPos,3]
			_nQtdeKitB 	:= _aBak[_nPos,4] 
			_nQtdeKitR 	:= _aBak[_nPos,5] 
			_cNumOrc	:= _aBak[_nPos,6]
			_cGrupo		:= _aBak[_nPos,7]
			_cCodItem	:= _aBak[_nPos,8]
			_nQtdeProd	:= _aBak[_nPos,9]

			Aadd(_aItem,{ "VS1_CLIFAT"	, VS1->VS1_CLIFAT})
			Aadd(_aItem,{ "VS1_LOJA"	, VS1->VS1_LOJA})
			Aadd(_aItem,{ "VS1_NUMORC"	,_cNumOrc})
			Aadd(_aItem,{ "NUMORCNOVO"	,_cOrcNovo}) 
			Aadd(_aItem,{ "VS1_XAGLU"	,_cAglutina})
			Aadd(_aItem,{ "VS3_GRUITE"	, _cGrupoKit}) 
			Aadd(_aItem,{ "VS3_CODITE"	, _cCodKit}) 
			Aadd(_aItem,{ "VS3_QTDITE"	, _nQtdeKitB}) 
			Aadd(_aItem,{ "VS3_PERDES"	, VS3->VS3_PERDES}) 
			Aadd(_aItem,{ "VS3_OPER"	, VS3->VS3_OPER}) 
			Aadd(_aItem,{ "VS3_CODTES"	, VS3->VS3_CODTES})
			Aadd(_aItem,{ "VS1_XTPPED"	, VS1->VS1_XTPPED})
			Aadd(_aItem,{ "VS3_XTPSUB"	, _cTpSub})
			//Ze solicitou para deixar as informacoes sera tratado de outra forma no select das posi??es do mesmo
			//Aadd(_aItem,{ "VS3_XITSUB"	, ""})  //deixar em branco no caso do KIT, conforme solicitacao Ze 17/08/2022, 00729891 
			Aadd(_aItem,{ "VS3_CODKIT"	, _cCodItem})
			Aadd(_aItem,{ "VS3_GRUKIT"	, _cGrupo})
			Aadd(_aItem,{ "VS3_QTDINI"	, _nQtdeKitB})  //a quantidade do KIT tem que ser alterada , conforme solicitacao Ze 17/08/2022
			Aadd(_aItem,{ "VS3_XDTSUB"	, Date()})
			Aadd(_aItem,{ "VS3_XHRSUB"	, Time()})
			Aadd(_aItem,{ "VS3_XAGLU"	, _cAglutina})
			Aadd(_aItem,{ "VS3_XUSUGL"	, RetCodUsr()})
			Aadd(_aItem,{ "VS3_XOBSAGL"	, _aObsVS3})
			Aadd(_aItem,{ "LXBO"		, _lXBO})
			Aadd(_aItem,{ "LAPAGAIT"	, _lApagaIT})
			Aadd(_aItem,{ "LBAKORDER"	, .T.})
			Aadd(_aItem,{ "NREGVS3"		, _nRegVS3 })
			Aadd(_aItem,{ "NREGVS1"		, VS1->(Recno()) })
			Aadd(_aOrc, _aItem)
			//Gravar na observacao
			_cObs := "Item " +AllTrim(_cCodItem)+ " "
			_cObs += "qtde " +AllTrim(STR(_nQtdeProd))+ " "
			_cObs += "BackOrder KIT Tipo "	+_cTipo+ " " 
			_cObs += "item " +AllTrim(_cCodKit)+ " "
			_cObs += "qtde " +AllTrim(STR(_nQtdeKitB))+ " "
			_cObs += "utilizado "+AllTrim(StR(_nQtdeKitR))+ " "
			aAdd(_aObs,_cObs)
		Next _nPos

		_lRet := U_XCLONEOR( _aOrc, /*_aCpoVazio*/, /*_lXBO*/, /*_lApagaIT*/, _aObs)	
	End Sequence

Return _lRet

//Avaliar se pode realizar fechamnto
Static Function ZPECF08CAR(_cNumOrc, _aBackOrder, _aSeqVS3, _nRegVS1, _aVS3Reg, _cLocal)
	Local _lRet 		:= .T. as logical
	Local _cNumSeq      := ""   as character
	//Garantir que esta posicionado no VS1 DAC 20/06/2022
	Default _nRegVS1 	:= VS1->(Recno()) 
	Default _cLocal	:= ""

	Begin Sequence
		//Montar novo orcamento caso tenha inconsistencias em itens DAC 08/02/2022
		If Len(_aBackOrder) > 0
			_lRet := U_XOFUNCLO( _cNumOrc, /*_cGrupo*/, /*_cCodProd*/, /*_nQtdeItem*/, /*_lZera*/, /*_aVazioCpo*/, _aBackOrder)
			If ! _lRet
				Aadd(_aMensAglu,"Ocorrerao problemas para clonar itens que nao possuem status para carregamento aos quais passriam para backorder <ZPECF08CAR> !")
				Break	
			EndIf
		EndIf	

		VS1->(DbGoto(_nRegVS1))
		VS3->(DbSetOrder(1))
		VS3->(MsSeek(XFilial("VS3")+_cNumOrc))
		If !VS3->(MsSeek(XFilial("VS3")+_cNumOrc))
			_lRet := .F.
			aAdd(_aMensAglu,"Nao localizado itens do orcamento "+_cNumOrc+" para ajuste parcial (ZPECF08PARC) do produto principal !")
			Break
		EndIF	
		//organizar a sequencia
		_cNumSeq := StrZero(0,Len(VS3->VS3_SEQUEN))
		_aSeqVS3 := Aclone({})
		_aVS3Reg := Aclone({})
		While VS3->(!Eof()) .and. VS3->VS3_NUMORC == _cNumOrc
			_cNumSeq 	:= Soma1(_cNumSeq)
			If ! RecLock("VS3",.F.)
				_lRet := .F.
				aAdd(_aMensAglu,"Nao foi possivel ajustar a sequencia dos itens, nao conseguiu bloquear registro !")
				Exit
			Endif
			VS3->VS3_SEQUEN := _cNumSeq
			//Atualizar para o armazem  quando estiver lendo o deposito deste processo  DAC 02/02/2023
			If !Empty(_cLocal)
				VS3->VS3_LOCAL 	:= _cLocal
				//VS3->VS3_SQCONF := ""   //STRZERO(Val(VS3->VS3_SEQUEN),Len(VS3->VS3_SQCONF))  //caso nao faca isto na troca da sequencia terei problemas na geracao do VM5 no retorno do carregamento DAC 04/02/2022 
			EndIf
			If !Empty(VS3->VS3_SQCONF) 
				VS3->VS3_SQCONF := ""   //caso nao faca isto na troca da sequencia terei problemas na geracao do VM5 no retorno do carregamento DAC 04/02/2022 
			Endif
			aAdd(_aSeqVS3, VS3->VS3_SEQUEN)
			aAdd(_aVS3Reg, VS3->(Recno()))
			//Envia o numero de registro para a nova funcao U_XRESCAOAPEC
			//aAdd(_aResVS3,VS3->(Recno())) 
			VS3->(MsUnlock())
			VS3->(DbSkip())
		EndDo

		If _lRet 
			//AJUSTAR VALORES E IMPOSTOS
			//U_ORCCALFIS(/*_cNumOrc*/,/*_lAtuaPreco*/)
			If VS1->VS1_STATUS <> "3"  //deixo passar caso seja bloqueio
				U_XFASEORC("4")
				If VS1->VS1_STATUS <> "4" 
					_lRet	:= .F.
					Aadd(_aMensAglu,"Ocorrerao problemas para mudanca de status carregamento <ZPECF08CAR> !")
					Break
				EndIf
			Endif	
		Endif

	End Sequence
Return _lRet


/*/{Protheus.doc} ZPECF008
Responsavel por Alterar as quantidades do orcamento e criar nova linha
@author 	DAC-Denilso
@since 		01/11/2021
@version 	undefined
@param 		cNumOrc, character, Numero do orcamento 
			cGrupo, character, Grupo de produto
			cCodItem, character, Codigo produto
			cLocal, character, Armazem
			cCodSubst, character, Codigo produto que substituira o original
			cGrupoSubst, character, Grupo do produto que substituira o original
			nQtdeItem, numeric, Qtde de item a ser processada
			nQtdePrd, numeric, Qtde do produto a ser substituida
			nSaldoSB2, numeric, Saldo atual do produto substituido
			cTpSub, character, Tipo de operacao para subsititucao ex 0=Normal;1=Substituido;2=Similar;3=Kit
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@return		logical, Verdadeiro ou falso
/*/
Static Function ZPECF08PARC( _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, _nQtdeItem, _nQtdePrd, _nSaldoSB2, _cTpSub, _lEncKit, _cPecKit )
	Local _lRet			:= .T. as logical
	Local _nQtdReal     := 0    as numeric
	Local _nValorUnit   := 0    as numeric
	Local _nTotal       := 0    as numeric
	Local _nRegVS3      := 0    as numeric
	Local _nSaldo       := 0    as numeric
	Local _lInclui 		:= .F.  as logical
	Local _nItenNovo 	:= 0    as numeric
	Default _nQtdePrd 	:= 0
	Default _cTpSub		:= ""
	Default _lEncKit	:= .F.	
	Default _cPecKit	:= "0"

	Begin Sequence
		If _nQtdePrd == 0						
			aAdd(_aMensAglu,"Quantidade a ser avaliada veio zerada no parametro, verificar para avaliar item Similar/Substituto !")
			_lRet  := .F.
			Break
		Endif
		//AJUSTAR TAMANHO 
		If Len(_cCodItem) < Len(VS3->VS3_CODITE)
			_cCodItem := _cCodItem + Space( Len(VS3->VS3_CODITE) - Len(_cCodItem) )  
		Endif
		If Len(_cCodSubst) < Len(VS3->VS3_CODITE)
			_cCodSubst := _cCodSubst + Space( Len(VS3->VS3_CODITE) - Len(_cCodSubst) )  
		Endif

		//Verificar se codigo Substituto ja esta gravado para nao ocorrer duplicidade em itens DAC 29/04/2022
		//Procuto o item principal para guardar posicao
		VS3->(DbSetOrder(2))  //VS3_FILIAL+VS3_NUMORC+VS3_GRUITE+VS3_CODITE+VS3_SEQUEN                                                                                                          
		If !VS3->(MsSeek(XFilial("VS3")+_cNumOrc+_cGrupo+_cCodItem))
			aAdd(_aMensAglu,"Nao localizado item "+_cCodItem+" com grupo "+_cGrupo+ " nos itens do orcamento, verificar para avaliar item Similar/Substituto !")
			_lRet  := .F.
			Break
		Else
			_nRegVS3 := VS3->(Recno())
		EndIf
		//verifico se ja existe o item subistituto para incluir ou alterar
		If VS3->(MsSeek(XFilial("VS3")+_cNumOrc+_cGrupoSubst+_cCodSubst))
			//Monto consistencia para nao perder armazem DAC 10/02/2022
			//SERA AVALIADO O ARMAZEM DO ITEM PRINCIPAL
			If Empty(_cLocal)   
				//nao deixar passar sem local pois interferira na reserva
				If Empty(VS3->VS3_LOCAL)
					aAdd(_aMensAglu,"Nao informado armazem para o item " +_cCodSubst+ " para produto substituto sequencia "+VS3->VS3_SEQUEN+" !")
					_lRet := .F.
					Break
				EndIf
				_cLocal	:= VS3->VS3_LOCAL
			EndIf 
			_lRet := ALTERAITParcial( VS3->(Recno()), _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, _nQtdeItem, _nQtdePrd, _nSaldoSB2, _cTpSub, _cPecKit,@_nSaldo )
			If ! _lRet
				Break
			Else
				_lInclui := .F.
			EndIf
		Else
			_lRet := INCLUIITParcial( _nRegVS3, _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, _nQtdeItem, _nQtdePrd, _nSaldoSB2, _cTpSub, _cPecKit )
			If ! _lRet
				Break
			Else
				_nItenNovo := VS3->VS3_QTDITE
				_lInclui := .T.
			EndIf
		EndIf	
						
		//Apos processar ajusto os valores dos campos
		VS3->(DbGoto(_nRegVS3))  //volta para o item principal
		//indica que ainda nao e para encerrar o processo de kit somente no ultimo registro do kit que encerra pois o mesmo e relativo a quentidade total DAC 09/02/2022
		If _cTpSub == "3" .and. !_lEncKit  
			If RecLock("VS3",.F.)
				VS3->VS3_QTDINI		:= VS3->VS3_QTDITE
				VS3->(MsUnlock())
			EndIf	
			//_nQtdeItem -= _nQtdePrd
			Break
		Endif		
		//Caso tenha sido utilizado nao podera ser deduzido 
		//If !Empty(VS3->VS3_XTPSUB)  .and. _nQtdeItem >= _nQtdePrd
		//	_nQtdeItem -= _nQtdePrd
			//Break
		//Endif
		//Atualizar valores do item original devera ser deduzido pois nao foi atendido parcialmente
		_nQtdeItem 		-= _nQtdePrd
		//_nQtdeDif 		:= _nQtdePrd
		If !_lEncKit .and. _nQtdePrd <= VS3->VS3_QTDITE
			_nQtdReal 	:=  VS3->VS3_QTDITE - _nQtdePrd
		Else
			_nQtdReal 	:= 0
		EndIf	
		//Atualizar registro existente ao qual foi substituido
		If ! RecLock("VS3",.F.)
			_lRet := .F.
			aAdd(_aMensAglu,"Nao foi possivel alterar registro na tabela VS3 (ZPECF08PARC) !")
			Break
		EndIf	

		If _nQtdReal <= 0 .and. (_nItenNovo == VS3->VS3_QTDINI .or._nItenNovo == 0)
			VS3->(DbDelete())
			VS3->(MsUnlock())
			Break
		Else
			_nQtdReal := VS3->VS3_QTDITE	
		EndIf	
		//ajustar os valores
		//_nQtdeDif 		-= _nQtdReal
		//quando a quantidade for menor ou igual a zero excluir o registro principal
		//nao deixar quantidade igual a zero causa problemas no processo DAC 07/02/2022
		_nValorUnit		:= U_XOFUNVTB(VS1->VS1_CLIFAT, VS1->VS1_LOJA, VS3->VS3_CODITE)
		//neste caso se nao conseguiu achar DA1 assume o valor que ja estava anteriormente nao necessario sair
		If _nValorUnit <= 0
			_nValorUnit 	:= VS3->VS3_VALPEC
			Aadd(_aMensAglu,"Nao encontrado tabela de preco para o item " +VS3->VS3_CODITE+ " para efetuar desconto Seguradora, nao foi aplicado desconto !")
			//no caso de alteracao assumir o valor da tabela conforme passado sempre utilizar valor tabela
		Else  
			VS3->VS3_VALPEC	:= _nValorUnit
		EndIf
		_nTotal 			:= _nQtdReal * _nValorUnit
		VS3->VS3_QTDITE 	:= _nQtdReal
		//VS3->VS3_QTDPED := _nQtdReal
		//VS3->VS3_QTDINI := _nQtdReal
		If VS3->VS3_PERDES > 0
			VS3->VS3_VALDES := _nTotal * VS3->VS3_PERDES / 100
		Else
			VS3->VS3_VALDES := 0
		EndIf
		VS3->VS3_VALTOT 	:= _nTotal - VS3->VS3_VALDES 
		//Se zerar pode sair ja realizou ajustes posso apagar o item principal
		VS3->(MsUnlock())
		//atualizo a quantidade necess?ria
		//_nQtdeItem -= _nQtdePrd
	End Sequence
	/* calcular somente no envio
	If _lRet
		U_ORCCALFIS(_cNumOrc)
	EndIf
	*/
Return _lRet


//Altera VS3 com quantidade parcial caso ja exista um item de produto substituto
Static Function ALTERAITParcial( _nRegVS3Sub, _cNumOrc, _cGrupo, _cCodItem, _cLocal  , _cCodSubst, _cGrupoSubst, _nQtdeItem, _nQtdePrd, _nSaldoSB2, _cTpSub, _cPecKit ,_nSaldo)
	Local _lRet			:= .T. as logical
	Local _nValorUnit   := 0    as numeric
	Local _nTotal       := 0    as numeric
	Local _nQtdeAtu     := 0    as numeric
	Local _nQtdTot      := 0    as numeric
	Local _cObs         := ""   as character

	Default _cPecKit := "0"
	Default _nSAldo := 0

	Begin Sequence
		VS3->(DbGoto(_nRegVS3Sub))  //reposiciona VS3
		If ! RecLock("VS3",.F.)
			_lRet := .F.
			aAdd(_aMensAglu,"Nao foi possivel Alterar registro de itens ref. tabela VS3 (ZPECF08PARC) !")
			Break
		Endif
		//guardo o quantidade atual
		_nQtdeAtu 			:= VS3->VS3_QTDITE
		If _cTpSub == "0"  //sendo somente parcial nao somar pois no parcial altera o mesmo registro com a quantidade ja definida os demais soman-se
			_nQtdTot 		:= _nQtdePrd
		Else
			_nQtdTot 		:= _nQtdeAtu + _nQtdePrd   //somo o que ja tinha no VS3 com o que irei acrescentar para obtr nova quantidade
		Endif	
		//VERIFICO VALOR UNItarIO
		_nValorUnit	:= U_XOFUNVTB(VS1->VS1_CLIFAT, VS1->VS1_LOJA, _cCodSubst)
		//garantir que nao fique zerado 
		If _nValorUnit <= 0
			Aadd(_aMensAglu,"Nao encontrado tabela de preco para o item " +VS3->VS3_CODITE+ " para efetuar desconto Seguradora, nao foi aplicado desconto !")
			_nValorUnit	:= VS3->VS3_VALPEC
		EndIf
		_nTotal 			:= _nQtdTot * _nValorUnit
		VS3->VS3_QTDITE		:= _nQtdTot
		_nSAldo := _nQtdTot
		//VS3->VS3_QTDINI		:= VS3->VS3_QTDITE
		VS3->VS3_VALPEC 	:= _nValorUnit 
		If VS3->VS3_PERDES > 0 
			VS3->VS3_VALDES := ROUND((_nTotal * VS3->VS3_PERDES / 100),2)
			VS3->VS3_VALTOT := 	_nTotal - VS3->VS3_VALDES
		Else
			VS3->VS3_VALTOT := _nTotal 
		Endif
		//Conforme Ze caso eja KIT gravar em branco para nao multiplicar estes valores no rel de acompanhamento DAC 17/08/2022
		
		/* Ze solicitou deixar o codigo substituto DAC 18/08/2022
		If _cTpSub <> "3" 
			VS3->VS3_XITSUB	:= ""
		*/
		If Empty(VS3->VS3_XITSUB)
			VS3->VS3_XITSUB	:= _cCodItem
		EndIF	
		VS3->VS3_XTPSUB := _cTpSub	
		VS3->VS3_XDTSUB := Date()	
		VS3->VS3_XHRSUB := Time()	
		VS3->VS3_XAGLU	:= _cAglutina
		VS3->VS3_XUSUGL	:= RetCodUsr()
		VS3->VS3_PECKIT := _cPecKit
		//omente para KIT
		If _cTpSub == "3"
			VS3->VS3_CODKIT := _cCodItem
			VS3->VS3_GRUKIT	:= _cGrupo
		EndIf	
		If _cTpSub == "0"
			_cObs := "ITEM PRODUTO " +AllTrim(_cCodItem)+ " AJUSTADO QUANTIDADE PARA ORCAMENTO "+_cNumOrc
			_cObs += " QTDE ANTERIOR "+AllTrim(STR(_nQtdeAtu))+ " ALTERADO PARA "+AllTrim(STR(_nQtdePrd))+" EM ITEM JA EXISTENTE"
			_cObs += " OPERACAO PARCIAL"
		Else
			_cObs := "ITEM PRODUTO " +AllTrim(_cCodItem)+ " SUBSTITUIDO POR "+ AllTrim(_cCodSubst)+ " ORCAMENTO "+_cNumOrc
			_cObs += " QTDE ANTERIOR "+AllTrim(STR(_nQtdeAtu))+ " ACRESCENTADA "+AllTrim(STR(_nQtdePrd))+" EM ITEM SUBSTITUIDO JA EXISTENTE"
			_cObs += " OPERACAO "+	If(_cTpSub=="1","SUBSTITUTO",;
									If(_cTpSub=="2","SIMILAR",;
									If(_cTpSub=="3","KIT",;
									"PARCIAL")))
		Endif	
		VS3->VS3_OBSAGL	:= 	Upper(_cObs) + CRLF + VS3->VS3_OBSAGL
		VS3->(MsUnlock())
		aAdd(_aMensAglu, Upper(_cObs))
	End Sequence
Return _lRet

//incluir registro novo  no VS3
Static Function INCLUIITParcial( _nRegVS3, _cNumOrc, _cGrupo, _cCodItem, _cLocal, _cCodSubst, _cGrupoSubst, _nQtdeItem, _nQtdePrd, _nSaldoSB2, _cTpSub, _cPecKit )
	Local _cAliasPesq	:= GetNextAlias()      as character
	Local _aEstruVS3 	:= VS3->(DbStruct())   as array
	Local _aVS3			:= {}                  as array
	Local _aItem		:= {}                  as array
	Local _lRet			:= .T.                 as logical
	Local _cObs			:= ""                  as character
	Local _nCount       := 0                    as numeric
	Local _nPos         := 0                    as numeric
	Local _nValorUnit   := 0                    as numeric
	Local _xValor                              as variant
	Local _nTotal       := 0                    as numeric
	Local _cNumSeq      := ""                   as character

	Default _cPecKit := "0"

	Begin Sequence
		//Posicionar SB1
		SB1->(DbSetOrder(1))
		SB1->(MsSeek(XFilial("SB1")+AllTrim(_cCodSubst)))
		//Sera Inclu?do verificar a proxima sequencia
		BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
			SELECT
				MAX(VS3.VS3_SEQUEN) AS SEQUEN
			FROM
				%Table:VS3% VS3
			WHERE
					VS3.VS3_FILIAL = %xFilial:VS3% 
				AND VS3.VS3_NUMORC = %Exp:_cNumOrc%
				AND VS3.%notDel%
		EndSQL	
		
		If (_cAliasPesq)->(Eof()) 
			aAdd(_aMensAglu,"Nao encontrado itens para orcamento " +_cNumOrc+ " nao sendo possivel montar o parcial !")
			_lRet := .F.
			Break
		EndIf
		
		//reposicionar o item que sera clonado parcialmente
		VS3->(DbGoto(_nRegVS3))
		_cNumSeq := (_cAliasPesq)->SEQUEN	 
		_cNumSeq := Soma1(_cNumSeq)
		_aItem 	:= {}
		
		//CONFORME ALINHADO COM Z? SERA UTILIZADO PARA VALOR UNITARIO O DA TABELA DA1
		_nValorUnit	:= U_XOFUNVTB(VS1->VS1_CLIFAT, VS1->VS1_LOJA, _cCodSubst)
		
		//Caso nao encontre tabela aborto processo
		If _nValorUnit <= 0
			Aadd(_aMensAglu,"Nao encontrado tabela de preco para o item " +_cCodSubst+ " para efetuar desconto Seguradora, nao foi aplicado desconto !")
			_lRet := .F.
			Break
		EndIf
		
		//totalizo pois necessitarei fazer algumas contas
		_nTotal := _nQtdePrd * _nValorUnit
		For _nPos := 1 To Len(_aEstruVS3)
			If AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_SEQUEN"
				_xValor := _cNumSeq
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_QTDITE"   //VS3_QTDPED | VS3_QTDINI"
				_xValor := _nQtdePrd
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_QTDEST"  //verificar se ira imprementar
				_xValor := _nSaldoSB2
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_LOCAL"  //verificar se ira imprementar
				_xValor :=  _cLocal 	//IIf(VS1->VS1_ORCACE$"1 ",SB1->B1_LOCPAD,GetMv("MV_RESITE"))
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_VALPEC"
				_xValor := _nValorUnit 
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_VALTOT"
				If VS3->VS3_PERDES > 0
					_xValor := _nTotal - ROUND((_nTotal * VS3->VS3_PERDES / 100),2)
				Else
					_xValor := _nTotal 
				EndIf	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_VALDES" .And. VS3->VS3_PERDES > 0 
				_xValor := ROUND((_nTotal * VS3->VS3_PERDES / 100),2)
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_CODITE"
				_xValor	:= _cCodSubst
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_GRUITE"
				_xValor	:= _cGrupoSubst
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XITSUB"
				/* Ze solicitou deixar o codigo DAC 18/08/2022
				If _cTpSub == "3"  //quando for KIT nao gravar VS3_XITSUB senao ira multiplicar no relatorio que e retirado conforme Ze 17/08/2022
					_xValor := ""
				Else		
				*/
				_xValor	:= VS3->(FieldGet(FieldPos(_aEstruVS3[_nPos,1])))
				If Empty(_xValor)
					_xValor	:= _cCodItem
				EndIF
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XTPSUB"
				_xValor := _cTpSub	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XDTSUB"
				_xValor := Date()	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XHRSUB"
				_xValor := Time()	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_OBSAGL"
				_cObs += "ITEM PRODUTO " +AllTrim(_cCodItem)+ " SUBSTITUIDO POR "+ AllTrim(_cCodSubst)+ " ORCAMENTO "+_cNumOrc
				_cObs += " OPERACAO "+	If(_cTpSub=="1","SUBSTITUTO",;
										If(_cTpSub=="2","SIMILAR",;
										If(_cTpSub=="3","KIT",;
										"PARCIAL")))
				_xValor := _cObs	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XAGLU" 
				_xValor := _cAglutina
			//para indicar que e kit - Peca faz parte de um kit - 0=Nao;1=Mandatorio;2=Correlato  
			//ElseIf _cTpSub == 3 .And. AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_PECKIT"
			//	_xValor :=  
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_XUSUGL"
				_xValor := RetCodUsr()	
			//a quantidade do KIT tem que ser alterada , conforme solicitacao Ze 17/08/2022	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_QTDINI" .and. _cTpSub <> "3"
				_xValor := _nQtdePrd
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_QTDINI" .and. _cTpSub == "3"
				_xValor := 0
			//quando for kit gravar odigo do item como substituto	
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_CODKIT" .and. _cTpSub == "3"
				_xValor := _cCodItem
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_GRUKIT" .and. _cTpSub == "3"
				_xValor := _cGrupo
			ElseIf AllTrim(_aEstruVS3[_nPos,1]) $ "VS3_PECKIT" 
				_xValor := _cPecKit
			Else
				_xValor	:= VS3->(FieldGet(FieldPos(_aEstruVS3[_nPos,1])))
			EndIf	
			aAdd(_aItem, {_aEstruVS3[_nPos,1],_xValor} )
		Next

		If Len(_aItem) == 0
			aAdd(_aMensAglu,"Nao foi possivel carregar dados dos itens para orcamento " +_cNumOrc+ " nao sendo possivel montar o parcial, comunicar ADM Sistemas !")
			_lRet := .F.
			Break
		EndIf

		aAdd(_aVS3,_aItem )
		//Inclui novo registro
		For _nCount := 1 To Len(_aVS3)
			If ! RecLock("VS3",.T.)
				_lRet := .F.
				aAdd(_aMensAglu,"Nao foi possivel incluir registro na tabela VS3 (ZPECF08PARC) !")
				Break
			Endif
			For _nPos := 1 To Len(_aEstruVS3)
				VS3->(FieldPut(_nPos, _aVS3[_nCount, _nPos,2]))
			Next	
			VS3->(MsUnlock())
		Next
		aAdd(_aMensAglu, Upper(_cObs))

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif 
Return _lRet

//Funcionalidade responsavel pelo retorno do orcamento a fase principal
//chamado pelo PE OXA011BOT
User Function ZPF8REV1()
	Local _cFase := If(VS1->VS1_STATUS=="F","A FATURAR",;
					If(VS1->VS1_STATUS=="C","CANCELADO",;
					"INICIAL")) as character
	Begin Sequence
		//If VS1->VS1_STATUS $ "X_C_0"  //Alterado conforme solicitacao JC - DAC 14/10/2022
		If VS1->VS1_STATUS $ "X_0"
			MSGINFO( "orcamento nao pode ser retornado para fase inicial pois fase do mesmo esta "+ _cFase+ " !!! ", "[ZPECF008] - Atencao" )
			Break
		EndIf
		//Conforme solicitado JC - DAC 14/10/2022 
		If VS1->VS1_STATUS $ "C"
			If !MsgYesNo( "orcamento foi Cancelado " + VS1->VS1_NUMORC + " Retornar a Fase Inicial  ? " )
				Break
			Else
				RetCancel()
				Break			
			EndIf
		ElseIf !MsgYesNo( "Deseja retornar Fase do orcamento "+VS1->VS1_NUMORC+" para Fase Inicial  ? " )
			Break
		EndIf
		U_XRETSTVS1(VS1->VS1_NUMORC, .T. /*_lTela*/)		
	End Sequence
Return Nil

//Volta status do orcamento para "0" 
Static Function RetCancel()
	RecLock('VS1',.F.)
		VS1->VS1_STATUS := '0'
		VS1->VS1_DATALT := Date()
		VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)
	VS1->(MsUnlock())
Return Nil

//opcao para atualizar reservas 
Static Function XTRANSRERVA()
	Local _lReserva := .T.                     as logical
	Local _lParcial := .F.                     as logical
	Local _cArmazem := "01"                    as character
	Local _aPar     := {}                      as array
	Local _aSays  	:= {}                      as array
	Local _aButtons	:= {}                      as array
	Local _aRet    	:= {}                      as array
	Local _aRegVS3	:= {}                      as array
	Local _nRet		:= 0                       as numeric
	Local _cTitle	:= "TransferEncia de Reservas" as character
	Local _cNumOrc	:= VS1->VS1_NUMORC         as character
	Local _cMsg     := ""                      as character
	Local _lRet     := .T.                     as logical
	Local _cOrigem  := ""                      as character
	Local _cDestino := ""                      as character
	Local _cArmDes  := ""                      as character
	Local _aMsg     := {}                      as array
	Local _nOpc     := 0                       as numeric

	Begin Sequence
		If VS1->VS1_STARES 	== "1"  //Reservado
			_lReserva := .F.
		ElseIf VS1->VS1_STARES 	== "3"  //Reservado
			_lReserva := .T.
		ElseIf VS1->VS1_STARES 	== "2"  //Parcial
			_lParcial := .T.	
		Endif

		If _lReserva
			_cOrigem 	:= _cArmazem
			_cDestino	:= AllTrim(GETMV("MV_RESITE"))    //'61' Codigo do Armazem de Pecas RESERVADAS  
		Else
			_cOrigem 	:= AllTrim(GETMV("MV_RESITE"))	
			_cDestino	:= If(Empty(_cArmDes) , _cArmazem 					, _cArmDes )   //'61' Codigo do Armazem de Pecas RESERVADAS  
		Endif
		If Empty(_cOrigem) .or. Empty(_cDestino)
			aAdd(_aMsg,"Nao informado armazem origem e ou destino para orcamento " +_cNumOrc+ ", nao sera realizada a Reserva comunicar ADM Sistemas!!! ")
			_lRet := .F.
			Break
		EndIf

		While .T.
			If _lReserva .and. !_lParcial
				aAdd(_aPar,{3,OemToAnsi("Retirar Reserva") ,2 ,{"1=Sim ","2=Nao"}	,60,"",.F.})  
			ElseIf !_lReserva .and. !_lParcial
				aAdd(_aPar,{3,OemToAnsi("Incluir Reserva") ,2 ,{"1=Sim ","2=Nao"}	,60,"",.F.})  
			ElseIf _lParcial
				aAdd(_aPar,{3,OemToAnsi("Retirar/Incluir Reservas Parcial") ,2 ,{"Retirar Reservas","Incluir Reservas"}	,120,"",.F.})  
			Endif
			Aadd(_aPar,{1,OemToAnsi("Armazem Origem") 	, _cOrigem	,"@!"		,".T."	,"NNR" 	,".T."	,50,.T.}) 
			Aadd(_aPar,{1,OemToAnsi("Armazem Destino") 	, _cDestino	,"@!"		,".T."	,"NNR" 	,".T."	,50,.T.}) 
			
			AADD(_aSays,OemToAnsi("Este Programa tem  como  Objetivo  realizar a transferEncia de Reservas"))
			AADD(_aSays,OemToAnsi("Permitindo que o Usuario realize ou retire a reserva de acordo com Armazem"))
			AADD(_aSays,OemToAnsi("Verificando se o orcamento possui ou nao reserva"))
			AADD(_aSays,OemToAnsi(""))
			AADD(_aSays,OemToAnsi("Clique no botao Parametros para alterar as definicoes da rotina."))
			AADD(_aSays,OemToAnsi("Depois clique no Botao OK."))
			AADD(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
			AADD(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
			AADD(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"XTRANSRERVA",.T.,.T.) 	}})

			FormBatch( "TransferEncia de Reservas", _aSays, _aButtons )
			If _nRet <> 1
				MSGINFO(OemToAnsi("Necessario informar os parametros"),OemToAnsi("Atencao")) 
				Loop
			Endif	
			If Len(_aRet) == 0
				MSGINFO(OemToAnsi("Necessario informar os parametros"),OemToAnsi("Atencao")) 
				Loop 
			Endif
	
			_cMsg	:= ""
			//quando for parcial deveraincluir o motivo para o ajuste parcial
			If !_lParcial
				_nOpc := _aRet[3]
				If _nOpc <= 0 .and. _nOpc > 2
					MSGINFO(OemToAnsi("Problemas na selecao contate o ADM Sistema"),OemToAnsi("Atencao"))  
					Loop
				Endif
				If _nOpc == 1
					_lReserva	:= .F.
				Else
					_lReserva	:= .T.
				EndIf	
				_cMsg := 	If(_nOpc==1	,"Deseja retirar as reservas dos itens que estao reservados neste orcamento parcial " ;
										,"Deseja incluir as reservas dos itens que estao reservados neste orcamento parcial " )

			ElseIf _lReserva 
				_cMsg := 	"Deseja retirar reservas"
			Else 
				_cMsg := 	"Deseja Incluir reservas"
			EndIf
			If !MsgYesNo( "Confirma "+_cMsg+" - orcamento "+_cNumOrc+" ?" )
				MSGINFO(OemToAnsi("Necessario  confirmacao dos parï¿½metros"),OemToAnsi("Atencao")) 
				Loop 
			Endif
			NNR->(DbSetOrder(1)) //NNR_FILIAL+NNR_CODIGO                                                                                                                                           
			If !NNR->(MsSeek(XFilial("NNR")+_cOrigem))
				MSGINFO(OemToAnsi("Armazem "+_cOrigem+" nao cadastrado !"),OemToAnsi("Atencao"))  
				Loop
			EndIf	
			If !NNR->(MsSeek(XFilial("NNR")+_cDestino))
				MSGINFO(OemToAnsi("Armazem "+_cDestino+" nao cadastrado !"),OemToAnsi("Atencao"))  
				Loop
			EndIf	
			//chegando aqui posso sair
			Exit
		EndDo

		If _nOpc <> 1
			Break
		EndIf	

		VS3->(DbSetOrder(1))
		If !VS3->(MsSeek(XFilial("VS3")+_cNumOrc))
			MSGINFO(OemToAnsi("Nao encontrados itens para o orcamento "+_cNumOrc+"  !"),OemToAnsi("Atencao"))  
			Break
		EndIf		

		While VS3->(!Eof()) .and. VS3->VS#_FILIAL == XFilial("VS3") .and. VS3->VS3_NUMORC == _cNumOrc
			//Qaundo for parcial e for retira tem que ter a reserva
			If _lParcial .and. 	aRet[1] == 1 .and. (  VS3->VS3_RESERV == "1" .or. !Empty(VS3->VS3_DOCSDB))  //foi inclu?do VS3_DOCSDB pois podem ter dados antigos onde somente era gravado este registro
				aAdd(_aRegVS3,VS3->(Recno()))
			//Qaundo for parcial e for retira tem que ter a reserva
			ElseIf _lParcial .and. 	aRet[1] == 2 .and. (  VS3->VS3_RESERV <> "1" .or. Empty(VS3->VS3_DOCSDB))  //foi inclu?do VS3_DOCSDB pois podem ter dados antigos onde somente era gravado este registro
				aAdd(_aRegVS3,VS3->(Recno()))
			Else
				aAdd(_aRegVS3,VS3->(Recno()))
			EndIf	
			VS3->(DbSkip())
		EndDo	
	End Sequence
Return _lRet

Static Function ZPEC08PROVisorio(_cAglutina, _cWhere, _cLocal, _cConectWis, _cCdEmpWIS)
	Local _lRet 		:= .T.                     as logical
	Local _cQuery		:= ""                      as character
	Local _cObs			:= "BYPASS ONDA "+_cAglutina as character
	Local _nStatus      := 0                        as numeric

	Begin Sequence
		_cQuery += "UPDATE  " +RetSqlName("VS1")+ " VS1" + CRLF
		_cQuery += "SET 	VS1.VS1_XAGLU 	= '" +_cAglutina+ "'" + CRLF
		_cQuery += " 	,	VS1.VS1_XONDA 	= '" +_cAglutina+ "'" + CRLF
		_cQuery += " 	,	VS1.VS1_XONDDT  = '" +DtOS(Date())+ "'" + CRLF
		_cQuery += " 	,	VS1.VS1_XONDHS  = '" +SubsTr(Time(),1,5)+ "'" + CRLF
		_cQuery += " 	,	VS1_DATALT  	= '" +DtOS(Date())+ "'" + CRLF
		_cQuery += " 	,	VS1_XHRALT	  	= '" +SubsTr(Time(),1,5)+ "'" + CRLF
		_cQuery += " 	,	VS1.VS1_OBSAGL 	=  RAWTOHEX('"+_cObs+ chr(13) + chr(10) +"' ||  NVL(UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(VS1.VS1_OBSAGL , 2000, 1)),' ') )" + CRLF   
		_cQuery += "WHERE VS1.D_E_L_E_T_  = ' '" + CRLF
		_cQuery += 		_cWhere
		_cQuery += " 	AND VS1.VS1_XBO = 'S' "+  CRLF	
		_cQuery += "	AND NOT EXISTS ( ( SELECT VS3.VS3_NUMORC" + CRLF 
		_cQuery += "		FROM  " +RetSqlName("VS3")+ " VS3" + CRLF 


		_cQuery += "		LEFT JOIN  " +RetSqlName("SB2")+ " B2VS3 	ON B2VS3.B2_FILIAL 	=  '" +XFilial("SB2")+ "'  AND B2VS3.B2_COD		= VS3.VS3_CODITE AND B2VS3.B2_LOCAL =  '" +_cLocal+ "' AND B2VS3.B2_QATU > 0 AND B2VS3.D_E_L_E_T_= ' '" + CRLF 
		_cQuery += "		LEFT JOIN  "+_cConectWis+ " WISVS3 ON RTRIM(LTRIM(WISVS3.CD_PRODUTO)) = RTRIM(LTRIM(VS3.VS3_CODITE)) 		AND WISVS3.CD_EMPRESA = " +_cCdEmpWIS + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("VPD")+ " VPD   	ON VPD.VPD_FILIAL  	=  '" +XFilial("VPD")+ "'  AND VPD.VPD_COD  	= VS3.VS3_CODITE AND VPD.D_E_L_E_T_	= ' ' " + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("SB2")+ " B2VPD 	ON B2VPD.B2_FILIAL 	=  '" +XFilial("SB2")+ "'  AND B2VPD.B2_COD 	= VPD.VPD_CODREL AND B2VPD.B2_LOCAL =  '" +_cLocal+ "' AND B2VPD.B2_QATU > 0 AND B2VPD.D_E_L_E_T_= ' '" + CRLF
		_cQuery += "		LEFT JOIN  "+_cConectWis+ " WISVPD ON RTRIM(LTRIM(WISVPD.CD_PRODUTO)) = RTRIM(LTRIM(VPD.VPD_CODREL)) 		AND WISVPD.CD_EMPRESA = " +_cCdEmpWIS + CRLF
		//Ajuste verificado que a pesquisa pode funcionar pela relacao do codigo e ou do relacionamento 
		_cQuery += "		LEFT JOIN  " +RetSqlName("VPD")+ " VPDA   	ON VPDA.VPD_FILIAL 	=  '" +XFilial("VPD")+ "'  AND VPDA.VPD_CODREL 	= VS3.VS3_CODITE AND VPDA.D_E_L_E_T_	= ' ' " + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("SB2")+ " B2VPDA 	ON B2VPDA.B2_FILIAL	=  '" +XFilial("SB2")+ "'  AND B2VPDA.B2_COD 	= VPDA.VPD_COD AND B2VPDA.B2_LOCAL =  '" +_cLocal+ "' AND B2VPDA.B2_QATU > 0 AND B2VPDA.D_E_L_E_T_= ' '" + CRLF
		_cQuery += "		LEFT JOIN  "+_cConectWis+ " WISVPDA ON RTRIM(LTRIM(WISVPDA.CD_PRODUTO)) = RTRIM(LTRIM(VPDA.VPD_COD)) 	AND WISVPDA.CD_EMPRESA = " +_cCdEmpWIS + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("VE9")+ " VE9   	ON VE9.VE9_FILIAL  	=  '" +XFilial("VE9")+ "'  AND VE9.VE9_ITEANT 	= VS3.VS3_CODITE AND VE9.D_E_L_E_T_= ' ' " + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("SB2")+ " B2VE9 	ON B2VE9.B2_FILIAL 	=  '" +XFilial("SB2")+ "'  AND B2VE9.B2_COD 	= VE9.VE9_ITENOV AND B2VE9.B2_LOCAL =  '" +_cLocal+ "' AND B2VE9.B2_QATU > 0 AND B2VE9.D_E_L_E_T_= ' '"+ CRLF
		_cQuery += "		LEFT JOIN  "+_cConectWis+ " WISVE9 ON RTRIM(LTRIM(WISVE9.CD_PRODUTO)) = RTRIM(LTRIM(VE9.VE9_ITEANT)) 		AND WISVE9.CD_EMPRESA = " +_cCdEmpWIS + CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("VE8")+ " VE8 		ON VE8.VE8_FILIAL 	=  '" +XFilial("VE8")+ "'  AND VE8.VE8_CODKIT 	= VS3.VS3_CODITE AND VE8.D_E_L_E_T_= ' ' "+  CRLF
		_cQuery += "		LEFT JOIN  " +RetSqlName("SB2")+ " B2VE8 	ON B2VE8.B2_FILIAL 	=  '" +XFilial("SB2")+ "'  AND B2VE8.B2_COD 	= VE8.VE8_CODITE AND B2VE8.B2_LOCAL =  '" +_cLocal+ "' AND B2VE8.B2_QATU > 0 AND B2VE8.D_E_L_E_T_= ' '"+ CRLF
		_cQuery += "		LEFT JOIN  "+_cConectWis+ " WISVE8 ON RTRIM(LTRIM(WISVE8.CD_PRODUTO)) = RTRIM(LTRIM(VE8.VE8_CODKIT )) 		AND WISVE8.CD_EMPRESA = " +_cCdEmpWIS + CRLF


		_cQuery += "		WHERE 	VS3.VS3_FILIAL = VS1.VS1_FILIAL"+  CRLF 
		_cQuery += "			AND VS3.VS3_NUMORC = VS1.VS1_NUMORC"+  CRLF
		_cQuery += "			AND 	VS3.D_E_L_E_T_ = ' '"+  CRLF
		_cQuery += "			AND (	( 	NVL( B2VS3.B2_QATU - B2VS3.B2_RESERVA - B2VS3.B2_QACLASS , 0) > 0 AND NVL( WISVS3.QT_ESTOQUE - WISVS3.QT_RESERVA_SAIDA, 0 )  > 0)"+  CRLF
		_cQuery += "				OR 	(	NVL( B2VPD.B2_QATU - B2VPD.B2_RESERVA - B2VPD.B2_QACLASS , 0) > 0 AND NVL( WISVPD.QT_ESTOQUE - WISVPD.QT_RESERVA_SAIDA, 0 )  > 0)"+  CRLF
		//Ajuste verificado que a pesquisa pode funcionar pela relacao do codigo e ou do relacionamento 
		_cQuery += "				OR 	(	NVL( B2VPDA.B2_QATU - B2VPDA.B2_RESERVA - B2VPDA.B2_QACLASS , 0) > 0 AND NVL( WISVPDA.QT_ESTOQUE - WISVPDA.QT_RESERVA_SAIDA, 0 )  > 0)"+  CRLF
		_cQuery += "				OR 	(	NVL( B2VE9.B2_QATU - B2VE9.B2_RESERVA - B2VE9.B2_QACLASS , 0) > 0 AND NVL( WISVE9.QT_ESTOQUE - WISVE9.QT_RESERVA_SAIDA, 0 )  > 0)"+  CRLF
		_cQuery += "				OR  NVL( B2VE8.B2_QATU,0 ) > 0 ) "+  CRLF
		_cQuery += "))"+  CRLF
		_nStatus := TcSqlExec(_cQuery)
		if (_nStatus < 0)
			_lRet := .F.
			MSGINFO("Erro ao gravar Status na tabela VS1 "+ TCSQLError() , "[ZPECF0008] - Atencao" )
		Endif
		TCRefresh("VS1")
	End Sequence
Return _lRet

//retorna as ondas que estao rodando
//Verificar se existe a possibilidade de utilizar a funcao http://tdn.totvs.com/pages/viewpage.action?pageId=6814895 
/* Nao esta sendo utilizada
A Funcao MayIUseCode tem o objetivo de reservar uma palavra , ou seja quando uma estacao reserva uma palavra, a outra nao conseguirah usar.
Podem ser reservadas ateh 20 palavras simultaneamente e estas palavras sao liberadas automaticamente nos seguintes pontos :
- Volta para o Menu
- VOlta para a mbrwose ou MarkBrowse
- no End Transaction
*/

Static Function ZPECF08OPEnonda( _cOnda, _aOndaPrc, _lJob ) 
	Local _cDir     := AllTrim(SuperGetMV( "CMV_PECXXX"  ,,"\sigapec\onda\prc" )) as character //processamento
	Local _cDirDocs := MsDocPath()   as character
	Local _cExtenc	:= "ond"         as character
	Local _cRef		:= "ONDASIGAPECPRC" as character
	Local _aMens	:= {}            as array
	Local _nPos     := 0             as numeric
	Local _nHd1     := 0             as numeric
	Local _cArq		:= ""            as character
	Local _aFiles   := {}            as array
	Local _lRet     := .T.           as logical
	Local _cDirOri  := ""            as character
	Local _cPedido  := ""            as character
	Local _cArqAW   := ""            as character

	Default _lJob	:= .T.

	Begin Sequence  
		_aOndaPrc	:= {}
		If SubsTr(_cDir,1,1) <> "\"
			_cDir := "\"+_cDir	
		Endif
		If SubsTr(_cDir,Len(_cDir),1) <> "\"
			_cDir := _cDir+"\"	
		Endif

		If !U_XVALIDPasta( {_cDirDocs+_cDir}, _lJob )
			aAdd(_aMens, "ZPECF008 [ZPECF08OPEnonda] - Nao foi possivel criar pasta "+_cDirOri+" e nem recriar a mesmapara Json para o Pedido "+_cPedido)
			Break
		Endif	

		_cDirOri := _cDirDocs+_cDir
		If !ExistDir( _cDirOri )
			aAdd(_aMens, "ZPECF008 [ZPECF08OPEnonda] - Nao foi possivel criar pasta "+_cDirOri+" para Json para o Pedido "+_cPedido)
			Break
		EndIf 
		_cArq := _cOnda+_cRef+DtOS(Date())+SubsTr(Time(),1,2)+SubsTr(Time(),4,2)

		//Se for para gravar arquivo
		_cArq := _cArq +"."+_cExtenc
		_nHd1 := FCreate(_cDirOri+_cArq)	                            
		If _nHd1 == -1              
			aAdd(_aMens, "ZPECF008 [ZPECF08OPEnonda] - Nao foi possivel criar o arquivo de Log para arquivo "+_cDirOri+_cArqAW+". Verifique com ADM Sistema!")
			Break
		Endif

		_aFiles := DIRECTORY(_cDirOri + "*."+_cExtenc )
		If Len(_aFiles) > 0
			For _nPos := 1 to Len(_aFiles)
				//Se nao conseguir apagar e porque nao terminou rodou a onda e nao devo utilizar estes arquivos no processo
				If Ferase(_aFiles(_aFiles)) == -1
					_nPos := AT(_cRef, _aFiles[_nPos])
		
					If _nPos > 0 
						aAdd(_aOndaPrc, SubsTr(_aFiles[_nPos], 1, _nPos -1))
					Endif	
				Endif
			Next
		Endif
	End Sequence
Return _lRet



//funcao responsavel pela contagem de picking enviado para RGLOG
Static Function XCONTERGLog( _cAglutina )
	Local _nEnviados 	:= 0                as numeric
	Local _cAliasPesq 	:= GetNextAlias()   as character

	Begin Sequence
		BeginSql Alias _cAliasPesq 
			SELECT 	NVL(COUNT(VS1.VS1_NUMORC),0) NREGENVIADOS
			FROM %table:VS1% VS1
			WHERE 	VS1.VS1_FILIAL 	= %XFilial:VS1%
				AND VS1.VS1_XAGLU  	= %Exp:_cAglutina%
				AND VS1.VS1_XPICKI <> ' '
				AND VS1.VS1_XDTEPI <> ' '
				AND VS1.%notDel%		 
		EndSql
		If (_cAliasPesq)->(!Eof()) 	
			_nEnviados := (_cAliasPesq)->NREGENVIADOS
		EndIf	
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif  
Return _nEnviados


//funcao responsavel pela contagem de picking nao enviado para RGLOG devido a algum problema
Static Function XCONTIRGLog( _cAglutina )
	Local _nCount 		:= 0                as numeric
	Local _cAliasPesq 	:= GetNextAlias()   as character

	Begin Sequence
		BeginSql Alias _cAliasPesq 
			SELECT 	NVL(COUNT(VS1.VS1_NUMORC),0) NINCONSISTENCIA
			FROM %table:VS1% VS1
			WHERE 	VS1.VS1_FILIAL 	= %XFilial:VS1%
				AND VS1.VS1_XAGLU  	= %Exp:_cAglutina%
				AND VS1.VS1_XPICKI <> ' '
				AND VS1.VS1_XDTEPI 	= ' '
				AND VS1.%notDel%		 
		EndSql
		If (_cAliasPesq)->(!Eof())
			_nCount := (_cAliasPesq)->NINCONSISTENCIA
		EndIf
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif  
Return _nCount


//funcao responsavel por retornar a quantidade dos registros bypass
Static Function XCONTBYPAss (_cAglutina )
	Local _nEnviados 	:= 0                as numeric
	Local _cAliasPesq 	:= GetNextAlias()   as character

	Begin Sequence
		BeginSql Alias _cAliasPesq 
			SELECT 	NVL(COUNT(VS1.VS1_NUMORC),0) NREGENVIADOS
			FROM %table:VS1% VS1
			WHERE 	VS1.VS1_FILIAL 	= %XFilial:VS1%
				AND VS1.VS1_XAGLU 	= %Exp:_cAglutina%	
				AND VS1.VS1_XONDA 	= %Exp:_cAglutina%
				AND VS1.%notDel%		 
		EndSql
		If (_cAliasPesq)->(!Eof()) 	
			_nEnviados := (_cAliasPesq)->NREGENVIADOS
		EndIf	
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif  
Return _nEnviados

/*/{Protheus.doc} ZPECF08LCC
Liberacao de Limite de Credito Parcial
@type function
@version  1.00
@author DAC Denilso
@since  06/12/2022
@param  cNumOrc, character, Numero de orcamento
@param 	nLimAvalia, numeric, Limite parcial para liberacao
@param 	aBackOrder, array, Registros ja grvados para backorder caso os tenha
@return     logical, Verdadeiro ou falso	
@history    06/12/2022,  DAC, PEC031 - Limite de Credito - Revitalizacao 
			Tratar limite de credito Parcial avaliando se bloqueia e ou libera parcialment
			21/03/2022 DAC	- GAP FIN100 - Revitalizacao Limite de Credito V2	
			Inclu?do fator para calculo percentual do orcamento para liberacao de credito parcial
/*/
Static Function ZPECF08LCC(_cNumOrc,_nLimAvalia, _aBackOrder)
Local _lAvaliaOrc   := SuperGetMV( "CMV_PEC032"  ,,.F. ) as logical //Avalia limite de credito por orcamento na Onda
Local _lAvaliaItem  := SuperGetMV( "CMV_PEC033"  ,,.F. ) as logical //Avalia limite de credito por itens orcamento Onda
Local _lRet			:= .T.                              as logical

Default _cNumOrc 	:= ""
Default _nLimAvalia	:= 0
Default _aBackOrder	:= {}
	
	//Se nao existe saldo nao validar processo
	If _nLimAvalia <= 0
		_lRet	:= .F.
		Return _lRet
	Endif

	//Nao faz validacoes de limite de credito
	If !_lAvaliaOrc .And. !_lAvaliaItem
		_lRet	:= .F.
		Return _lRet
	Endif
	//Caso nao esteja bloqueao n?ao validar
	If VS1->VS1_STATUS <> "3"
		_lRet	:= .F.
		Return _lRet
	EndIf
	//tem que informar o numero do orcamento senao e erro
	If Empty(_cNumOrc)
		aAdd(_aMensAglu,"[ZPECF08LCC] orcamento  nao Informado na validacao do limite de credito !")
		_lRet := .F.
		Return _lRet
	EndIf

	//Reposicionar orcamento, caso nao localize aborta
	If AllTrim(_cNumOrc) <> AllTrim(VS1->VS1_NUMORC)
		VS1->(DbSetOrder(1))
		If !VS1->(MsSeek(XFilial("VS1")+_cNumOrc))
			aAdd(_aMensAglu,"[ZPECF08LCC] orcamento "+ AllTrim(_cNumOrc) +" nao localizado na calidacao do limite de credito !")
			_lRet := .F.
			Return _lRet
		Endif
	Endif
	
	//Verificar o valor total do orcamento em relacao ao limite de credito
	If _lAvaliaOrc 		
		_lRet 	:= ZPECF8LCAO(_cNumOrc, _nLimAvalia, _aBackOrder)
	EndIf
	//Verifica por item e pode realizar o item parcial
	//If _lAvaliaItem  .and. (!_lAvaliaOrc .or. !_lRet)
	If !_lRet .and. _lAvaliaItem   
		_lRet	:= ZPECF8LCAI(_cNumOrc, _nLimAvalia, VS1->(Recno()), _aBackOrder)
	EndIf
	If !_lRet
		Aadd(_aMensAglu,"[ZPECF08LCC] Nao foi possivel utilizar credito parcial de "+AllTrim(STR(_nLimAvalia))+", nao se enquadrando aos valores existentes !")
	EndIf
Return _lRet

/*/{Protheus.doc} ZPECF8LCAO
Avaliacao de limite de credito por orcamento
@type function
@version 1.00
@author DAC Denilso
@since 06/12/2022
@param _cNumOrc, character, Numero de orcamento
@param _nLimAvalia, numeric, Limite parcial para liberacao
@param _aBackOrder, array, Registros ja gravados para backorder caso os tenha
@return logical, Verdadeiro ou falso
@ Obs		Foi implementado o fator de calculo percentual para avaliar o limite nesta funcionalidade, 
			pois a mesma tem que ser para todo o orcamento nao podendo ser utilizada na avaliacao de itens
@history    06/12/2022,  DAC, PEC031 - Limite de Credito - Revitalizacao 
			Tratar limite de credito Parcial avaliando se bloqueia e ou libera parcialment
			21/03/2022 DAC	- GAP FIN100 - Revitalizacao Limite de Credito V2	
			Inclu?do fator para calculo percentual do orcamento para liberacao de credito parcial
/*/
Static Function ZPECF8LCAO(_cNumOrc, _nLimAvalia, _aBackOrder)
Local _cAliasPesq   := GetNextAlias()          as character
Local _nRedBO       := SuperGetMV("CMV_PEC035",,100) as numeric
Local _lAvalia		:= .T.                     as logical
Local _cObs			:= ""                      as character
Local _nValPrd 		:= 0                       as numeric
Local _nFatorLimite	:= 0                       as numeric
Local _nPosCpo      := 0                       as numeric

Begin Sequence
	_cObs 	:= "[ZPECF08LCC] OR?AMENTO COM LIMITE DE CR?DITO "+AllTrim(Transform(_nLimAvalia,PesqPict("VS1","VS1_VTOTNF ")))+" AVALIANDO LIBERA?ao POR LIMITE DE CR?DITO"
	_cObs 	+= CRLF
	//Necessario fazer o select e avaliar se gerou orcamentos que atendam os limites
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT NVL(VS3.R_E_C_N_O_,0) NREGVS3 	
		FROM %Table:VS3% VS3
		WHERE VS3.VS3_FILIAL 		= %xFilial:VS3%
			AND VS3.VS3_NUMORC 		= %Exp:_cNumOrc%
			AND VS3.VS3_QTDITE		> 0
			AND VS3.%notDel%
		ORDER BY VS3.VS3_VALTOT	
	EndSql

	(_cAliasPesq)->(DbGotop())
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGVS3 == 0
		_cObs += "Nao localizado itens do orcamento "+_cNumOrc
			_cObs 	+= CRLF
		Break
	EndIf

	_lZerado := .F. 

	While (_cAliasPesq)->(!Eof()) 
		VS3->(DbGoto( (_cAliasPesq)->NREGVS3))
		//Verifica se o item esta no Backorder
		_nPosCpo := Ascan(_aBackOrder,{|x| AllTrim(x[2]) == AllTrim(VS3->VS3_CODITE)}) 	 
		//Caso esteja no BackOrder e nao tenha referencia ao item que substitui e ou se e normal nao possui saldo e sera apagado
		If _nPosCpo > 0 .And. Empty(VS3->VS3_XTPSUB)
			(_cAliasPesq)->(DbSkip())
			Loop	
		EndIf
		if VS3->VS3_VALTOT <= 0 .OR. VS3->VS3_VALPEC <= 0
			_lAvalia := .F.
			_lZerado := .T.
			Break
		endIf
		//_nValPrd += VS3->VS3_VALTOT
		//_nValPrd += VS3->VS3_VALTOT + VS3->VS3_VALPIS + VS3->VS3_VALCOF + VS3->VS3_ICMCAL//VS3->VS3_VALTOT
		_nValPrd += VS3->VS3_VALTOT + VS3->VS3_VICMSB//VS3->VS3_VALTOT
		(_cAliasPesq)->(DbSkip())
	EndDo	

	If _nValPrd == 0
		_lAvalia := .F.
		Break 
	Endif	

	//DAC 21/03/2023
	//aplicado o percentual para verificar se poderaou nao utilizar o limite para o total da nota
	//este fator foi criado tendo em consideracao que poderaliberar um orcamento que ja esteja parado baseado num percentua informado no parametro
	//caso atinja este valor no limite existente para utilizacao de credito a nota sera liberada no seu valor total (maior que o fator) conforme alinhado equipe CAOA

	//Fator de reducao do orcamento percentual aceitavel para liberacao do orcamento no seu valor total DAC 21/03/2023
	If _nRedBO > 100
		_nRedBO := 100
	Endif

	_nFatorLimite := _nValPrd //* (_nRedBO/100) conforme alinhado com Ze avaliar o valor total DAC 24/01/2023
	If _nLimAvalia < _nFatorLimite
		_lAvalia := .F.
	Endif
End Sequence

If _lAvalia
	_cObs += "Produtos com valor total "+AllTrim(Transform(_nValPrd,PesqPict("VS1","VS1_VTOTNF ")))+" Limite Parcial de " +AllTrim(Transform(_nLimAvalia,PesqPict("VS1","VS1_VTOTNF ")))+" Aprovado Limite de Credito Parcial" 
Else
	_cObs += "Produtos com valor total "+AllTrim(Transform(_nValPrd,PesqPict("VS1","VS1_VTOTNF ")))+" Limite Parcial de " +AllTrim(Transform(_nLimAvalia,PesqPict("VS1","VS1_VTOTNF ")))+" nao Aprovado pelo Limite de Credito Parcial" 
Endif

_cObs 	+= CRLF
_cObs	:= Upper(_cObs)
Aadd(_aMensAglu,Upper(_cObs))
//Gravo informacoes do processo
VS1->(RecLock("VS1",.F.))
	//Se o Status esta igual a 3 e liberei algum parcial atualizo o status para 0 Normal
	If _lAvalia .And. VS1->VS1_STATUS == "3"
		VS1->VS1_STATUS := "0"
		if _lZerado
			VS1->VS1_XBO := "E"
		endif
	Endif
	VS1->VS1_DATALT := Date()
	VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)
VS1->(MsUnlock())

Return _lAvalia  //neste caso sempre volto vervadeiro

/*/{Protheus.doc} ZPECF8LCAI
Avaliacao de limite de credito orcamento item a item
@type function
@since       06/12/2022
@param      _cNumOrc 	, character, Numero de orcamento
			_nLimAvalia , numeric,  parcial para liberacao
			_aBackOrder , array, Registros ja grvados para backorder caso os tenha
@return     logical, Verdadeiro ou falso
@author     DAC Denilso
@version    1.00
@project	GRUPO CAOA - Liberacao de Limite de Credito Parcial
@since      06/12/2022
@ Obs		Esta funcao nao irautilizar fator de reducao para avaliar limite a mesma avalia item a item
			para liberar limite parcial DAC 21/03/2023
@history    06/12/2022,  DAC, PEC031 - Limite de Credito - Revitalizacao 
			Tratar limite de credito Parcial avaliando se bloqueia e ou libera parcialment
			21/03/2022 DAC	- GAP FIN100 - Revitalizacao Limite de Credito V2	
			Inclu?do fator para calculo percentual do orcamento para liberacao de credito parcial
/*/

Static Function	ZPECF8LCAI(_cNumOrc, _nLimAvalia, _nRegVS1, _aBackOrder)
	Local _cAliasPesq   := GetNextAlias() as character
	Local _lRet 		:= .F.            as logical //indica se foi utilizado o limite de credito
	Local _nLimCredito	:= 0              as numeric
	Local _aObs			:= {}             as array
	Local _aBak			:= {}             as array
	Local _lParcial		:= .F.            as logical
	Local _lZera		:= .F.            as logical
	Local _cObs			:= ""             as character
	Local _nQtdePrd     := 0              as numeric
	Local _nValorPrd    := 0              as numeric
	Local _nValPrd      := 0              as numeric
	Local _nPos         := 0              as numeric
	Local _nQtdeBak     := 0              as numeric
	Local _nPosCpo      := 0              as numeric
	Local _nQtdMinima   := 1              as numeric
	Local _lQtdMIn      := .T.            as logical
	Local _lItemZero    := .F.            as logical

	//Guardo o valor do limite de credito pois sera alterado caso possa utilizar o mesmo
	_nLimCredito	:= _nLimAvalia
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT NVL(VS3.R_E_C_N_O_,0) NREGVS3 	
		FROM %Table:VS3% VS3
		WHERE VS3.VS3_FILIAL 		= %xFilial:VS3%
			AND VS3.VS3_NUMORC 		= %Exp:_cNumOrc%
			AND VS3.VS3_QTDITE		> 0
			AND VS3.%notDel%
		ORDER BY VS3.VS3_VALTOT	
	EndSql

	(_cAliasPesq)->(DbGotop())

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGVS3 == 0
		Return .F.// Break
	EndIf 

	Aadd( _aObs,"[ZPECF08LCC] ORCAMENTO COM LIMITE DE CREDITO PARCIAL "+AllTrim(Transform(_nLimAvalia,PesqPict("VS3","VS3_VALTOT")))+" AVALIANDO LIBERACAO POR LIMITE DE CREDITO")
	
	While (_cAliasPesq)->(!Eof()) 
		VS3->(DbGoto( (_cAliasPesq)->NREGVS3))
		//Verifica se o item esta no Backorder
		_nPosCpo := Ascan(_aBackOrder,{|x| AllTrim(x[2]) == AllTrim(VS3->VS3_CODITE)}) 	 
		//Caso esteja no BackOrder e nao tenha referencia ao item que substitui e ou se e normal nao possui saldo e sera apagado
		If _nPosCpo > 0 .And. Empty(VS3->VS3_XTPSUB)
			(_cAliasPesq)->(DbSkip())
			Loop	
		EndIf

		_nQtdMinima :=  Posicione("SB1",1,xFilial("SB1")+VS3->VS3_CODITE,"B1_LOTVEN")

		if _nQtdMinima < 1
			_nQtdMinima := 1
		endif
		//Avaliar credito se  e possivel utilizar  para todo o produto
		_nQtdePrd 	:= 0
		_lParcial	:= .F.
		//_nValPrd    := VS3->VS3_VALTOT + VS3->VS3_VALPIS + VS3->VS3_VALCOF + VS3->VS3_ICMCAL
		_nValPrd    := VS3->VS3_VALTOT + VS3->VS3_VICMSB
	
		IF VS3->VS3_VALPEC <= 0 .or. VS3->VS3_VALTOT <= 0
			_lItemZero  := .T.
			_lParcial	:= .F.
			_lRet 		:= .F.
			_lQtdMIn 	:= .F.
		ElseIf _nValPrd  <= _nLimCredito
			_nLimCredito 	-= _nValPrd
			_nQtdePrd		:= VS3->VS3_QTDITE 
			_lRet 			:= .T.
		ElseIf VS3->VS3_QTDITE > 1   
			_nValorPrd 	:=  Round(VS3->VS3_VALPEC + ((VS3->VS3_VICMSB) / VS3->VS3_QTDITE),2)
		
			For _nPos := 1 To VS3->VS3_QTDITE
				If _nValorPrd <= _nLimCredito
					_nLimCredito 	-= _nValorPrd
					_nQtdePrd 		++
					if _nQtdePrd >= _nQtdMinima
						_lParcial		:= .T.
						_lRet 			:= .T.
						_lQtdMIn 		:= .T.
					Else
						_lParcial	:= .F.
						_lRet 		:= .F.
						_lQtdMIn 	:= .F.
					EndIf
				Else
					Exit
				Endif	
			Next		
		Endif
		//Caso atenda verificar se ja existe BakOrder  caso sim atualizar o processo deve ser com o parcial
		If _lItemZero
			Aadd( _aObs,"PROD "+AllTrim(VS3->VS3_CODITE)+" ESTA COM VALOR INVALIDO "+AllTrim(Transform(VS3->VS3_VALPEC,PesqPict("VS3","VS3_VALPEC"))))
			Aadd( _aObs,"GERACAO DO PICKING CANCELADO")
			_aBak := {}
			/*aAdd(_aBak, { 	VS3->(Recno()),;
								_nQtdeBak,;
								_aObs[Len(_aObs)],;
								_lZera,;
								VS3->VS3_QTDITE;
							})*/

		ElseIf _nQtdePrd > 0 .and. _lQtdMIn 
			If _lParcial	
				_lZera 		:= .F.
				_nQtdeBak	:= VS3->VS3_QTDITE - _nQtdePrd

				aAdd( _aObs,"GERADO BACKORDER PROD "+AllTrim((VS3->VS3_CODITE))+ " NA QUANTIDADE " +AllTrIm(STR(_nQtdeBak))+" LIMITE DE CREDITO PARCIAL ATUALIZADO "+AllTrim(Transform(_nLimCredito,PesqPict("VS3","VS3_VALTOT"))) ) 

				if _lQtdMIn
					Aadd( _aObs,"QUANTIDADE MINIMA DO PROD " + AllTrim((VS3->VS3_CODITE))+ " ATINGIDA " +AllTrIm(STR(_nQtdMinima))+" PARA LIBERACAO LIMITE DE CREDITO PARCIAL " ) 
				endIf

				aAdd(_aBak, { 	VS3->(Recno()),;
								_nQtdeBak,;
								_aObs[Len(_aObs)],;
								_lZera,;
								VS3->VS3_QTDITE;
							})
			Else
				_nQtdeBak	:= VS3->VS3_QTDITE 
			Endif

			aAdd( _aObs,"PROD "+AllTrim(VS3->VS3_CODITE)+" LIBERADO POR L.C. PARCIAL UTILIZADO QTDE "+AllTrIm(STR(_nQtdePrd))+" DE "+AllTrIm(STR(VS3->VS3_QTDITE))+" LIMITE DE CREDITO ATUALIZADO "+AllTrim(Transform(_nLimCredito,PesqPict("VS3","VS3_VALTOT"))) ) 
			
			//tenho que ajustar a quantidade
			VS3->(RecLock("VS3",.F.))
			VS3->VS3_QTDITE := _nQtdePrd
			VS3->VS3_VALTOT := _nQtdePrd * (ROUND(VS3->VS3_VALPEC*(1-(VS3->VS3_PERDES/100)),2))//erro valor total Orc Orig em desmbr por LC
			VS3->VS3_OBSAGL	:= VS3->VS3_OBSAGL + CRLF  + _aObs[Len(_aObs)]
			VS3->(MsUnlock())
		Else
			//Caso nao atenda tenho que jogar para o Backorder	 
			//Neste caso se o item ja estiver em backorder somar a quantidade de item pois o mesmo nao esta com saldo e dever? ficar fora do pedido
			_lZera	:= .T.   //neste caso zero para tirar o item do pedido pois caso possa utilizar os itens de limite de credito este nao poder? existir
			
			aAdd( _aObs,"PROD "+AllTrim(VS3->VS3_CODITE)+" NAO UTILIZADA QTDE "+AllTrIm(STR(VS3->VS3_QTDITE))+" DEVIDO NAO TER LIMITE "+AllTrim(Transform(_nLimAvalia,PesqPict("VS3","VS3_VALTOT"))))
			
			if !(_lQtdMIn)
				aAdd( _aObs,"PRODUTO " + AllTrim((VS3->VS3_CODITE))+ " NAO ATINGIU A QUANTIDADE MINIMA " + AllTrIm(STR(_nQtdMinima)) + ", PARA LIBERACAO DE CREDITO ITEM NAO PODERA SER DESMEMBRADO" ) 
			endIf

			aAdd(_aBak, { 	VS3->(Recno()),;
							VS3->VS3_QTDITE,;
							_aObs[Len(_aObs)],;
							_lZera,;
							VS3->VS3_QTDITE;
						})
		Endif
		(_cAliasPesq)->(DbSkip())
	EndDo

	//Caso tenha liberacao e exista liberacao parcial
	If _lRet .and. Len(_aBak) > 0 .and. !_lItemZero
		//Criar rotina para gerar orcamento com bloqueio de credito (lembrar de nao marcar BO)
		_lRet := ZPECF8LCGR(_aBak, _nRegVS1)
	EnDif

	VS1->(DbGoto(_nRegVS1))
	_cObs := ""

	For _nPos := 1 To Len(_aObs)
		_cObs	+= Upper(_aObs[_nPos]) + CRLF
	Next

	Aadd(_aMensAglu,Upper(_cObs))

	//Gravo informacoes do processo
	VS1->(RecLock("VS1",.F.))
		//Se o Status esta igual a 3 e liberei algum parcial atualizo o status para 0 Normal
		If _lItemZero
			VS1->VS1_STATUS := "0"
			VS1->VS1_XBO	:= "E"
		ElseIf _lRet .And. VS1->VS1_STATUS == "3" 
			VS1->VS1_STATUS := "0"
			VS1->VS1_XBO	:= "N"
		Endif
		
		VS1->VS1_DATALT := Date()
		VS1->VS1_XHRALT	:= SubsTr(Time(),1,5)
	VS1->(MsUnlock())

Return _lRet

//Gravar dados em matriz para backorder
Static Function ZPECF8LCBK(_nReg, _cProd, _nQtde, _cObs, _lZera)
	Local _aRet := {} as array
	Default _lZera := .F.
	Begin Sequence
		_aRet := { 	_nReg,;
					_cProd,;
					_nQtde,; 
					_cObs,;
					_cObs}
	End Sequence
Return _aRet

/*
				aAdd(_aBak,{	(_cAliasPesq)->NREGVS3,;
						 		VS3->VS3_CODITE,;
								VS3->VS3_QTDITE,; 
								_aObs[Len(_aObs)],;
								.T.,;    ///*_LXBO*/
								//_lZera /*indica se zera ou*/})
*/

Static Function ZPECF8LCGR(_aBak, _nRegVS1)

	Local _lRet 		:= .T.                                 as logical
	Local _cTpSub		:= "4"                                 as character //Bloqueio de Credito
	Local _aItem		:= {}                                  as array
	Local _aOrc 		:= {}                                  as array
	Local _aObs			:= {}                                  as array
	Local _cNumOrc   	:= VS1->VS1_NUMORC                     as character
	Local _cOrcNovo 	:= VS1->(GetSXENum("VS1","VS1_NUMORC")) as character
	Local _cStatus 		:= "3"                                 as character //bloqueado limite de credito
	Local _nPos         := 0                                    as numeric
	Local _nRegVS3      := 0                                    as numeric
	Local _nQtdeItem	:= 0                                    as numeric
	Local _cObs 		:= ""                                   as character
	Local _lZera		:= .F.                                  as logical
	Local _nQtdeOri     := 0                                    as numeric

	Default _aBak		:= {}
	Default _nRegVS1	:= 0

	If Len(_aBak) == 0 
		_lRet := .F.
		Break
	EndIf	
	//Gravar os itens do processo caso nao esteja fornecido tem que estar posicionado no registo
	If _nRegVS1 > 0 
		VS1->(DbGoto(_nRegVS1))
	Endif

	For _nPos := 1 To Len(_aBak)
		_aItem 		:= Aclone({})
		_nRegVS3 	:= _aBak[_nPos,1]
		_nQtdeItem	:= _aBak[_nPos,2]
		_cObs 		:= _aBak[_nPos,3]
		_lZera		:= _aBak[_nPos,4] 
		_nQtdeOri 	:= _aBak[_nPos,5]    
		VS3->(DbGoto(_nRegVS3))
		aAdd(_aItem,{ "VS1_CLIFAT"	, VS1->VS1_CLIFAT})
		aAdd(_aItem,{ "VS1_LOJA"	, VS1->VS1_LOJA})
		aAdd(_aItem,{ "VS1_NUMORC"	, VS1->VS1_NUMORC})
		aAdd(_aItem,{ "NUMORCNOVO"	, _cOrcNovo}) 
		aAdd(_aItem,{ "VS1_XAGLU"	, _cAglutina})
		aAdd(_aItem,{ "VS1_STATUS"	, _cStatus})
		aAdd(_aItem,{ "VS3_GRUITE"	, VS3->VS3_GRUITE}) 
		aAdd(_aItem,{ "VS3_CODITE"	, VS3->VS3_CODITE}) 
		aAdd(_aItem,{ "VS3_QTDITE"	, _nQtdeItem}) 
		aAdd(_aItem,{ "VS3_PERDES"	, VS3->VS3_PERDES}) 
		aAdd(_aItem,{ "VS3_OPER"	, VS3->VS3_OPER}) 
		aAdd(_aItem,{ "VS3_CODTES"	, VS3->VS3_CODTES})
		aAdd(_aItem,{ "VS1_XTPPED"	, VS1->VS1_XTPPED})
		aAdd(_aItem,{ "VS3_XTPSUB"	, _cTpSub})
		//aAdd(_aItem,{ "VS3_QTDINI"	, _nQtdeItem})  
		aAdd(_aItem,{ "VS3_XDTSUB"	, Date()})
		aAdd(_aItem,{ "VS3_XHRSUB"	, Time()})
		aAdd(_aItem,{ "VS3_XAGLU"	, VS1->VS1_XAGLU})
		aAdd(_aItem,{ "VS3_XUSUGL"	, RetCodUsr()})
		aAdd(_aItem,{ "VS3_XOBSAGL"	, {_cObs}})
		aAdd(_aItem,{ "LXBO"		, .F.})
		aAdd(_aItem,{ "LAPAGAIT"	, _lZera})
		aAdd(_aItem,{ "LBAKORDER"	, .T.})
		aAdd(_aItem,{ "NREGVS3"		, _nRegVS3 })
		aAdd(_aItem,{ "NREGVS1"		, VS1->(Recno()) })
		aAdd(_aOrc, _aItem)
		
		//Gravar na observacao
		_cObs := "Item " +AllTrim(VS3->VS3_CODITE)+ " "
		_cObs += "qtde original " +AllTrim(STR(_nQtdeOri ))+ " "
		_cObs += "qtde alterada " +AllTrim(STR(_nQtdeItem))+ " "
		_cObs += "BackOrder limite de credito Tipo "	+_cTpSub+ " " 
		_cObs += "orcamento referencia " +AllTrim(_cNumOrc)+ " "
		_cObs += _aBak[_nPos,3]
		aAdd(_aObs, Upper(_cObs))
		
	Next _nPos

	_lRet := U_XCLONEOR( _aOrc, /*_aCpoVazio*/, /*_lXBO*/, /*_lApagaIT*/, _aObs)	

	U_XFUNIPOSTO(_cOrcNovo, '02'/*cEmpAnt*/, cFilAnt, .F. /*_lJob*/)
Return _lRet

/*/{Protheus.doc} ZPECF8TVS3
Responsavel por verificar se pode liberar o orcamento para carregamento que esteja com tipo de pedido TransferEncia para FDR
@author 	DAC-Denilso
@since 		07/02/2023
@version 	undefined
@param 		_cNumOrc - Numero do orcamento 
@project    MIT044-GAP_PECCD07-08-09 Aglutinar  V3
@type 		function
@obs 
@menu       Nao Informado
@return		_lRet	- Verdadeiro ou falso  
@history    /*/
Static Function	ZPECF8TVS3(_cNumOrc, _cMarca, _aBackOrder, _cConectWis, _cCdEmpWIS, _cLocal, _cTPedTransf)
Local _lRet 		:= .F.            as logical
Local _lSepara		:= .F.            as logical
Local _lParcial		:= .F.            as logical
Local _cAliasPesq	:= GetNextAlias() as character
Local _cArmazem		:= _cLocal        as character
Local _aBak			:= {}             as array
Local _nPos         := 0              as numeric
Local _nSaldoSB2    := 0              as numeric
Local _nQtdeItem    := 0              as numeric
Local _cCodProd     := ""             as character
Local _cGrupo       := ""             as character
Local _nQtdePrd     := 0              as numeric
Local _nQtdeParc    := 0              as numeric
Local _nSaldo       := 0              as numeric
Local _lZera        := .F.            as logical
Local _cObs         := ""             as character

Begin Sequence
	_cConectWis := "%"+_cConectWis+"%"
	_cCdEmpWIS 	:= "%"+_cCdEmpWIS+"%"

	//--PRODUTOS COM SALDO EM CODIGOS ALTERNATIVOS(IT.REL/SUBST/CORRELATO) + CONSULTA WIS		
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT DISTINCT 
			VS3.VS3_NUMORC 
		, 	VS3.VS3_CODITE 
		, 	VS3.VS3_GRUITE 
		, 	VS3.VS3_LOCAL 
		, 	VS3.VS3_CODTES 
		, 	VS3.VS3_QTDITE  AS  QTDE_TOTAL 
		, 	VS3.VS3_SEQUEN 
		, 	SB1.B1_MSBLQL
		, 	SB1.B1_XNUMINM 
		, 	SB1.B1_XVLDINM 
		, 	AVG(	CASE WHEN VS3.VS3_CODITE IS NOT NULL 
				THEN
				(	SELECT NVL((B2VS3.B2_QATU - B2VS3.B2_RESERVA - B2VS3.B2_QACLASS),0) 
					FROM %Table:SB2%  B2VS3 
					WHERE 	B2VS3.B2_FILIAL		= %xFilial:SB2%	
						AND B2VS3.B2_COD 		= VS3.VS3_CODITE 										
						AND B2VS3.B2_LOCAL 		= %Exp:_cArmazem%
						AND B2VS3.%notDel% 
				) 
	  	  		ELSE 
					0	  
	  	  		END ) AS SLD_VS3
		,	AVG(COALESCE(VS3.R_E_C_N_O_,0)) NREGVS3 	
		FROM %Table:VS3% VS3
		LEFT  JOIN %Table:SB1% SB1
			ON SB1.B1_FILIAL 		= %xFilial:SB1%
			AND SB1.B1_COD 			= VS3.VS3_CODITE
			AND SB1.%notDel%
		WHERE VS3.VS3_FILIAL 		= %xFilial:VS3%
			AND VS3.VS3_NUMORC 		= %Exp:_cNumOrc%
			AND VS3.%notDel%
		GROUP BY  VS3.VS3_NUMORC 
				, VS3.VS3_CODITE 
				, VS3.VS3_GRUITE 
				, VS3.VS3_LOCAL 
				, VS3.VS3_CODTES 
				, VS3.VS3_QTDITE   
				, VS3.VS3_SEQUEN 
				, SB1.B1_MSBLQL
				, SB1.B1_XNUMINM 
				, SB1.B1_XVLDINM 
		ORDER BY VS3.VS3_NUMORC, VS3.VS3_SEQUEN
	EndSql
//	TCSetField(_cAliasPesq,'VS3_CODITE','C',TamSx3("B2_COD")[1],0)

 	If (_cAliasPesq)->(Eof())  
		_lRet := .F.
		aAdd(_aMensAglu,"orcamento nao possui itens localizados !")
		Break	
	Endif
	
	_lSepara	:= .F.  //indica se tera algum item que sera separado
	_aBackOrder := {}
	
	While (_cAliasPesq)->(!Eof())
		//Ajustar tamanho codigo produto
		//_cArmazem	:= (_cAliasPesq)->VS3_LOCAL
		_cCodProd 	:= AllTrim((_cAliasPesq)->VS3_CODITE)
		_cGrupo		:= (_cAliasPesq)->VS3_GRUITE

		//Conforme solicitacao JC e Fabio caso nao tenha TES Abortar o orcamento inteiro
		If 	Empty((_cAliasPesq)->VS3_CODTES)
			aAdd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" com TES nao informado no item do orcamento !")
			_lSepara	:= .F.  //indica se tera algum item que sera separado
			_aBackOrder  := {}
			Break	
		Endif

		//Nao deixar com armazem em branco	
		If Empty((_cAliasPesq)->VS3_LOCAL)
			aAdd(_aMensAglu,"Armazem do Produto "+ AllTrim(_cCodProd) +" nao informado no item do orcamento !")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
							_cCodProd,;
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;  					//_Lxbo
							.T. ,;
							""})  					//_lZera
   			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		Endif
		//GAP098 acrescentado nao deixar passar produto bloqueado DAC 24/11/2023
		//Verificar se esta bloqueado
		//Tratamento de trasferencia para FDR por tipo de pedido DAC 08/02/2023
		If (_cAliasPesq)->B1_MSBLQL == "1"  
			aAdd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" bloqueado nao sera permitido faturar !")
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
			 				_cCodProd,; 
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;							//_Lxbo 
							.T. ,;
							""})							//_lZera	
	   		(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf		

		If (_cAliasPesq)->VS3_VALPEC == 0 .or. (_cAliasPesq)->VS3_VALTOT == 0
			Aadd(_aMensAglu,"Produto "+ AllTrim(_cCodProd) +" nao teve preco informado no item do orcamento !")
			Aadd(_aBak,{(	_cAliasPesq)->NREGVS3,;
							_cCodProd,;
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;  					//_Lxbo
							.T. })  					//_lZera
   			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		Endif

		//GAP098 | Desmembrar itens bloqueados por inventario - Alteracao funcionalidade de verificacao saldo WIS e Protheus DAC 08/11/2023
		_oSaldoPec:CarregaCAOAPEC(_cCodProd, _cArmazem, _cGrupo, _cMarca, /*nSaldoSB2*/)
		If Len(_oSaldoPec:_aError) > 0  //ocorreu problemas no calculo
			For _nPos := 1 To Len(_oSaldoPec:_aError)
				aAdd(_aMensAglu,_oSaldoPec:_aError[_nPos])
			Next
			aAdd(_aBak,{(	_cAliasPesq)->NREGVS3,;
							_cCodProd,; 
							(_cAliasPesq)->QTDE_TOTAL,;
							_aMensAglu[Len(_aMensAglu)],; 
							.T. ,;							//_Lxbo 
							.T. ,;
							""})							//_lZera	
			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf
		_nSaldoSB2 := _oSaldoPec:_nSaldoPEC

		//Avaliar e tratar item parcial quando for parcial deverautilizar o saldo do B2 e o restante deveragerar separacao via Bakorder
		If (_cAliasPesq)->QTDE_TOTAL <= _nSaldoSB2  //possui saldo posso processar
			_lSepara := .T.   //ja indico que existira separacao
			(_cAliasPesq)->(DbSkip())  //Devo verificar se existem outros itens
			Loop
		EndIf
		//Verificar utilizacao do parcial
		aAdd(_aMensAglu,"Produto "+AllTrim(_cCodProd)+" armazem "+_cArmazem+" nao possui saldo suficiente para faturamento, saldo atual " +AllTrim(Transform(_nSaldoSB2,"@E 999,999.999")))	
		 _nQtdeParc := 0  
		 _nQtdePrd  := 0
		 _lParcial	:= .F.
 		//Caso nao possua quantidade suficiente  tenho que avaliar parcial
		If (_cAliasPesq)->QTDE_TOTAL > _nSaldoSB2 .and.  _nSaldoSB2 > 0
			_nQtdeItem := (_cAliasPesq)->QTDE_TOTAL - _nSaldoSB2
			//quando possui saldo e o mesmo nao atende total montar parcial para este saldo
			_nQtdePrd  := (_cAliasPesq)->QTDE_TOTAL- _nQtdeItem
			_nQtdeParc := _nQtdePrd   //(_cAliasPesq)->QTDE_TOTAL
			//ja ajusto com a quantidade parcial pois caso  nao faca nao ira faturar esta quantidade, o restante devraser avaliado e ou gerar backorder DAC 02/05/08
			If !ALTERAITParcial( (_cAliasPesq)->NREGVS3, _cNumOrc, _cGrupo, _cCodProd, _cArmazem, _cCodProd, _cGrupo, _nQtdePrd, _nQtdePrd, _nSaldoSB2, "0" ,,@_nSaldo)
				_lSepara := .F.
				Break
			EndIf	
			_lParcial 	:= .T.  //indica que usou parcial
			_lSepara 	:= .T.
		Else
			_nQtdeItem := (_cAliasPesq)->QTDE_TOTAL
		EndIf

		If _nQtdePrd > 0  //significa que utilizou parcial nao podendo zerar
			_lZera := .F.
		Else
			_lZera := .T.
		Endif	 

		If _lParcial
			_cObs := If(Len(_aBak) > 0,"","Utilizado saldo parcial "+AllTrim(STR(_nQtdeParc))+" de acordo com tipo de pedido transferencia FDR "+_cTPedTransf+" armazem "+_cArmazem) 
		Else
			_cObs := If(Len(_aBak) > 0,"","Nao possui Saldo  para a transfereria FDR conforme parametrizacao tipo de pedido "+_cTPedTransf+" armazem "+_cArmazem) 
		Endif

		aAdd(_aBak,{	(_cAliasPesq)->NREGVS3,;
						 _cCodProd,; 
						_nQtdeItem,; 
						_cObs,;
						.T.,;   
						_lZera,;
						""})

		If Len(_oSaldoPec:_aMsg) > 0	
			For _nPos := 1 To Len(_oSaldoPec:_aMsg)
				aAdd(_aMensAglu,_oSaldoPec:_aMsg[_nPos])
			Next _nPos
		Endif

	   (_cAliasPesq)->(DbSkip())
	Enddo
End Sequence
//no caso que conseguiu passar um item posso fazer backorder, caso nao nao gerar backorder
If _lSepara .and. Len(_aBak) > 0
	For _nPos := 1 To Len(_aBak)
		aAdd(_aBackOrder,_aBak[_nPos])
	Next	
EndIf	

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lSepara

//DAC Denilso 	19/05/2023 	-  
/*/{Protheus.doc} ZPECF08R07
Responsavel por Gerar relatorio Relacao Carga  - Barueri
@author 	DAC-Denilso
@since 		19/05/2023
@version 	undefined
@param 		aOndaRel, array, Ondas geradas no processo  
@project    PEC042 - Controle de saldo e e-mail apos integracao de armazenagem - Geracao do relatorio ZPECR007 no final de qualquer onda 
@type 		function
@menu       Nao Informado
/*/

Static Function	ZPECF08R07(_aOndaRel)
	Local aRetP 	:= {} as array
	Local _cOndaRel	:= "" as character
	Local _nPos     := 0  as numeric

	Begin Sequence
		If Len(_aOndaRel) == 0
			Break
		Endif
		
		_cOndaRel := ""
		
		For _nPos := 1 To Len(_aOndaRel)
			If _aOndaRel[_nPos,07] > 0  //Enviados
				_cOndaRel += (_aOndaRel[_nPos,1]+";")
			Endif	
		Next
		
		//Nao existem enviados
		If Empty(_cOndaRel)
			Break
		Endif	

		_cOndaRel := SubsTr(_cOndaRel,1,Len(_cOndaRel)-1)
		
		//passar parametros para a 
		aAdd( aRetP , _cOndaRel)  	//Onda
		aAdd( aRetP	, Date()) 		//Data Inicial
		aAdd( aRetP	, Date()) 		//Data Final
		aAdd( aRetP , Space(TamSx3("VS1_XMARCA")[1]))			//Marca
		aAdd( aRetP ,.F.)			//HYU - Hyundai
		aAdd( aRetP ,.F.)			//CHE - Chery
		aAdd( aRetP ,.F.)			//SBR - Subaru
		aAdd( aRetP , Space(TamSx3("VS1_XPICKI")[1]))			//Pick Inicial
		aAdd( aRetP , Repl("Z",TamSx3("VS1_XPICKI")[1]))			//Pick Final
		aAdd( aRetP , Space(TamSx3("A1_COD")[1]))			//Cliente

		U_ZPECR007(aRetP)	
	End Sequence
Return Nil

//Tela final com resumo do processamento
Static Function ZPECF08RESumo(_aOndaRel)
	
	Local oBrowse   := Nil               as object
	Local oModal    := Nil               as object
	Local aBrwData  := {}                as array
	Local aBrwModel := {}                as array
	Local aBrwCol   := {}                as array
	Local aBrwFil   := {}                as array
	Local aCoors    := FwGetDialogSize() as array
	Local _nPos     := 0                 as numeric

    //DEFINE DIALOG oDlg TITLE "Processamento Ona" FROM 180,180 TO 550,700 PIXEL
	aBrwData := _aOndaRel
	aAdd(aBrwModel,{"Aglutina"			,"@!" 			 	,Len(VS1->VS1_XAGLU)	, 00	, 1	})	
	aAdd(aBrwModel,{"Armazem"			,"@!" 				,Len(VS3->VS3_LOCAL)	, 00	, 1	})	
	aAdd(aBrwModel,{"Desc. Armazem"		,"@!" 				,Len(NNR->NNR_DESCRI)	, 00	, 1	})	
	aAdd(aBrwModel,{"Total Registros"	,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Selecionados"	 	,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Lidos"				,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Gerados"			,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Enviados"			,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Problemas Envio"	,"@E 9999,999" 		,08						, 00	, 1	})	
	aAdd(aBrwModel,{"Iniciado em"		,"@!" 				,15						, 00	, 1	})	
	aAdd(aBrwModel,{"Finalizado em"		,"@!" 				,15						, 00	, 1	})	
	
	For _nPos := 1 To Len(aBrwModel)
    	aAdd(aBrwFil, {aBrwModel[_nPos,1], aBrwModel[_nPos,1], 'C', aBrwModel[_nPos,3], aBrwModel[_nPos,4], aBrwModel[_nPos,2]} )
    	aAdd(aBrwCol, FwBrwColumn():New())
    	aBrwCol[Len(aBrwCol)]:SetData( &('{ || aBrwData[oBrowse:nAt,' + cValToChar(_nPos) + ']}') )
    	aBrwCol[Len(aBrwCol)]:SetTitle(aBrwModel[_nPos,1])
    	aBrwCol[Len(aBrwCol)]:SetPicture(aBrwModel[_nPos,2])
    	aBrwCol[Len(aBrwCol)]:SetSize(aBrwModel[_nPos,3])
    	aBrwCol[Len(aBrwCol)]:SetDecimal(aBrwModel[_nPos,4])
    	aBrwCol[Len(aBrwCol)]:SetAlign(aBrwModel[_nPos,5])
	Next _nPos

	oModal := FwDialogModal():New()

    oModal:SetTitle('Processamento Onda')
    oModal:SetEscClose(.F.)
    oModal:SetSize(aCoors[3] / 2.7, aCoors[4] / 2.9)
    oModal:CreateDialog()

    oModal:EnableFormBar(.T.)
    oModal:CreateFormBar()

    oBrowse := FwBrowse():New()
    oBrowse:SetDataArray()
    oBrowse:SetArray(aBrwData)
    oBrowse:SetColumns(aBrwCol)
    //oBrowse:SetSeek(, aBrwSeek)
    oBrowse:SetUseFilter()    
    oBrowse:SetFieldFilter(aBrwFil)
    oBrowse:SetOwner(oModal:GetPanelMain())
    oBrowse:Activate()
    oModal:AddButton('Sair'    , { || oModal:DeActivate() }, 'Sair',,.T.,.F.,.T.,)
	oModal:Activate()
Return Nil	

Static Function	fAtuLimC(_aOndaRel)

	Local _nPos     := 0                as numeric
	Local cTabAtu   := GetNextAlias()   as character
	Local cLstAglu  := ""               as character
	Local _cOndaRel := ""               as character

	If Len(_aOndaRel) == 0
		Return
	EndIf

	_cOndaRel := ""
	For _nPos := 1 To Len(_aOndaRel)
		If _aOndaRel[_nPos, 07] > 0  //Enviados
			_cOndaRel += (_aOndaRel[_nPos, 1]+";")
		Endif
	Next

	If Empty(_cOndaRel)
		Return
	EndIf

	_cOndaRel := SubsTr(_cOndaRel, 1, Len(_cOndaRel) - 1)
	cLstAglu  := "%" + FormatIn(_cOndaRel, ";") + "%"

	BeginSQL Alias cTabAtu
		SELECT
			  VS1.VS1_CLIFAT
		FROM
			  %Table:VS1% VS1
		WHERE 
				VS1.VS1_FILIAL = %xFilial:VS1%
			AND VS1.VS1_XAGLU IN %Exp:cLstAglu%
		GROUP BY
			  VS1.VS1_CLIFAT
	EndSQL

	DBSelectArea(cTabAtu)

	WHile (cTabAtu)->(!Eof())
		//Atualizar limite de credito
		U_ZFATF014((cTabAtu)->VS1_CLIFAT, "", "")
		(cTabAtu)->(DbSkip())
	End

	(cTabAtu)->(DbCloseArea())
Return
