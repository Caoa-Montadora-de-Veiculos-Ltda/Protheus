#include "totvs.ch"
#include "protheus.ch"
#include "topconn.ch"
#include "fwbrowse.ch"
#include 'fwmvcdef.ch'
/*
=====================================================================================
Programa.:              CVMSER01    
Autor....:              Alex Lima 
Data.....:              29/09/2018
Descricao / Objetivo:   ComunicaÃ§Ã£o dos arquivos de veÃ­culos com o sistema SERPRO
Doc. Origem:

Solicitante:            CAOA - Matriz An�polis
Uso......:              Geral
Obs......:              Nova regra DI

=====================================================================================
{Protheus.doc} CVMSER01
//TODO GeraÃ§Ã£o do arquivo para envio.
@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@Obs 		Sem a variavel do Filtro trara diversos registos que possuem a marcaÃ§Ã£o ok
@History	GAP298 - Ajuste no marcar todos na geraÃ§Ã£o do SERPRO DAC 27/11/2024
					 Implementado Pesquisa com filtro utilizado no Browse
					 Alterado para utilizar FWMarkBrowse
					 Implementado Regua 
					 Implementado retorno nas sub funÃ§Ãµes 
					 Retirado MVC, Retirado Set Menu
@history    16/12/2026; Joni; Merge dos ajustes de Produ��o com os do projeto.
*/

Static cEnter := Chr(13)+Chr(10)
Static oBrowse

User function CVMSER01()
Local aArea   := GetArea()
//Local oBrowse
Local _lRet 
Local _oSay
Local y 		
	
Private cMarca      := "OK"
Private cCadastro   := OemToAnsi("Integracao com o SERPRO")
Private cPerg       := "CVMSER01"
Private cFiltro 	:= " "
Private aDadosLi	:= {}

	// Cria as perguntas em SX1
	//CriaSX1()

    // Monta tela de paramentos para usuario, se cancelar sair
	If !Pergunte(cPerg,.T.)
	   Return
	Endif
	
	// Popula SZ4
	//U_CVMSER2P()
	FwMsgRun(,{ |_oSay| U_CVMSER2P( @_lRet, @_oSay ) }, "Selecionando registros", "Aguarde...")  
	If !_lRet 
		Return Nil
	Endif 
   	cFiltro 	:= " "
	aDadosLi	:= {}
    If !Empty(MV_PAR03) 
	    cFiltro += "Z4_CODMAR = '"+SUBS(MV_PAR03,1,3)+"' "   
	    If MV_PAR04 == 1  //selecionou que tem que ler arquivo
			U_ZVEIF006()
			If Len(aDadosLi) > 0
				cFiltro += " AND ( "
	        	For y := 1 TO Len(aDadosLi)
		    		If aDadosLi[y][1] <> "CHASSI"   
        	         	cFiltro += "TRIM(LTRIM(Z4_CHASSI)) = '" + AllTrim(aDadosLi[y][1]) +"' "+ If(y < Len(aDadosLi) , " OR "," )")
        			ENDIF
        		Next y
	    		MsgInfo("Foram localizados: "+ cValToChar(Len(aDadosLi)) ,"Chassis")	
			Else 
	    		//MsgInfo("N�o Foram localizados Chassis")	
				Return nil
    		Endif
		Endif 
    Endif

	// Instanciamento da Classe de Browse
	oBrowse := FWMarkBrowse():New()
	oBrowse:SetAlias('SZ4')
	oBrowse:SetDescription(OemToAnsi(cCadastro))   //Vei�culos
    oBrowse:SetFieldMark( 'Z4_MARKBR' )
    //oBrowse:SetValid({||U_ZVF2VLD()})
    oBrowse:DisableDetails()
	oBrowse:DisableReport()
    oBrowse:SetOnlyFields({"Z4_MARKBR","Z4_LOTE","Z4_OPEMOV","Z4_VEIC","Z4_CHASSI","Z4_MODELO","Z4_DESCRI","Z4_ANOFAB","Z4_ANOMOD","Z4_ARQENV","Z4_DTAENV","Z4_ARQRET","Z4_DTARET","Z4_CODRET","Z4_DESCRET"})
	//oBrowse:AddFilter('Veiculos Serpro',"@ VV1_IMOBI = '1' OR (VV1_ESTVEI = '0' AND ( ( VV1_SITVEI='0' AND VV1_TRACPA<>' ' ) OR VV1_SITVEI IN ('2','8') ))",.t.,.t.,)
	oBrowse:AddFilter('Veiculos Serpro',"@ "+cFiltro,.t.,.t.,)

	//Legendas
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)==''   .And. AllTrim(Z4_ARQENV)=='' ", "BR_BRANCO", "Nenhuma acao tomada")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)==''   .And. AllTrim(Z4_ARQENV)<>'' ", "BR_AZUL"  , "Arquivos Gerados")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)=='OK' .And. AllTrim(Z4_ARQRET)<>'' ", "BR_VERDE" , "Retorno com sucesso")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)<>'OK' .And. AllTrim(Z4_ARQRET)<>'' ", "BR_VERMELHO", "Retorno com Falha")


	//oBrowse:AddButton("Pesquisar"							, { || AxPesqui()                      		} , , , , .F. , 1 )
 	oBrowse:AddButton("Gera arquivo"  	, { || FWMsgRun(, {|_oSay| U_CVMSER2G( cFiltro ) }, "Gerar Arquivo", "Gerando Arquivo") 	},,,, .F., 1 )  
 	oBrowse:AddButton("Retorna arquivo"	, { || FWMsgRun(, {|_oSay| U_CVMSER2R( )         }, "Retorno Arquivo", "Processando Retorno") },,,, .F., 1 )  
	oBrowse:AddButton("Visualizar"		, { || AxVisual("SZ4",SZ4->(Recno()),2)													},,,, .F. , 2 )
	oBrowse:AddButton("Legenda"			, { || U_CVMSER2L()                      												},,,, .F. , 2 )

	//oBrowse:AddButton("Gera arquivo"						, { || U_CVMSER2G( cFiltro )               	} , , , , .F. , 1 )
	//oBrowse:AddButton("Retorna arquivo"					, { || U_CVMSER2R()                      	} , , , , .F. , 1 )

	/*
	oBrowse := FWMarkBrowse():New()
	oBrowse:SetAlias('SZ4')
	oBrowse:SetDescription(OemToAnsi(cCadastro))   //VeÃ­culos
    oBrowse:SetFieldMark( 'Z4_MARKBR' )
//    oBrowse:SetValid({||U_ZVF2VLD()})
    oBrowse:DisableDetails()
	oBrowse:DisableReport()

	//Instanciando o FWMBrowse - Somente com dicionÃ¡rio de dados
	//oBrowse:= FWMBrowse():New()
	//Setando a tabela de cadastro de chassis par envio SERPRO
	//oBrowse:SetAlias('SZ4')
	//Setando a descriÃ§Ã£o da rotina
	//oBrowse:SetDescription(cCadastro)
	//Exibiando somente os campos referentes ao cadastro 
    oBrowse:SetOnlyFields({"Z4_MARKBR","Z4_LOTE","Z4_OPEMOV","Z4_VEIC","Z4_CHASSI","Z4_MODELO","Z4_DESCRI","Z4_ANOFAB","Z4_ANOMOD","Z4_ARQENV","Z4_DTAENV","Z4_ARQRET","Z4_DTARET","Z4_CODRET","Z4_DESCRET"})

	//Filtrando os registros 
	oBrowse:SetFilterDefault( cFiltro )

	//Legendas
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)==''   .And. AllTrim(Z4_ARQENV)=='' ", "BR_BRANCO", "Nenhuma aÃ§Ã£o tomada")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)==''   .And. AllTrim(Z4_ARQENV)<>'' ", "BR_AZUL"  , "Arquivos Gerados")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)=='OK' .And. AllTrim(Z4_ARQRET)<>'' ", "BR_VERDE" , "Retorno com sucesso")
	oBrowse:AddLegend(" AllTrim(Z4_CODRET)<>'OK' .And. AllTrim(Z4_ARQRET)<>'' ", "BR_VERMELHO", "Retorno com Falha")
	*/
	//Ativa o Browse
	oBrowse:Activate()
	RestArea(aArea)
Return nil



 /*/{Protheus.doc} CVMSER2L
//TODO Cria legenda para usuario identificar os registros
@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@type 		function
/*/
User Function CVMSER2L()
Local aCor := {}
	
	aAdd(aCor,{"BR_BRANCO", 	"Nenhuma acao tomada"})
	aAdd(aCor,{"BR_AZUL", 		"Arquivos Gerados"})
	aAdd(aCor,{"BR_VERDE", 		"Retorno com sucesso"})
	aAdd(aCor,{"BR_VERMELHO", 	"Retorno com Falha"})
	
	BrwLegenda(cCadastro,OemToAnsi("Registros de processamentos"),aCor)
Return Nil 


/*/{Protheus.doc} CVMSER2G
//TODO GeraÃ§Ã£o do arquivo para envio.
@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@Obs 		Sem a variavel do Filtro trara diversos registos que possuem a marcaÃ§Ã£o ok
@History	GAP298 - Ajuste no marcar todos na geraÃ§Ã£o do SERPRO DAC 27/11/2024
					 Implementado Pesquisa com filtro utilizado no Browse
					 Retirar seleÃ§Ã£o	
/*/
User Function CVMSER2G(  _cFiltro )
Local aArea 		:= GetArea()
Local lRet 			:= .F.
Local _cAliasPesq	:= GetNextAlias()   
Local _cWhere		:= ""
Local _cMarca 		:= oBrowse:Mark()

Default _cFiltro := ""

	If !Empty(_cFiltro) 
		_cWhere := " AND "+ _cFiltro
	Endif
	_cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias temporÃ¡rio 
		SELECT 	SZ4.R_E_C_N_O_ NREGSZ4
		FROM  %Table:SZ4% SZ4 
		WHERE 	SZ4.Z4_FILIAL 	=  %xFilial:SZ4% 
			AND SZ4.Z4_MARKBR	=  %Exp:_cMarca% 
			AND SZ4.Z4_CODRET 	<> 'OK'
			AND SZ4.%notDel%
			%Exp:_cWhere%
	EndSql
	(_cAliasPesq)->(DbGoTop())
	If (_cAliasPesq)->(Eof())
		MsgInfo("Nao existem itens selecionados para gerar o arquivo. Por favor selecione algum item.", "Selecionar itens")
		Return Nil
	Endif 

	Private aRegs 	:= {}
	aRegs 	:= {}
	While (_cAliasPesq)->(!Eof())
		SZ4->(DbGoto((_cAliasPesq)->NREGSZ4))
	   	aAdd( aRegs, {	SZ4->Z4_FILIAL,; 
						SZ4->Z4_CHASSI,;
						SZ4->Z4_LOTE,;
						SZ4->Z4_OPEMOV,;
						(_cAliasPesq)->NREGSZ4}) 
		//Retirar Selecao
		RecLock("SZ4", .F.)
		SZ4->Z4_MARKBR 	:= ""
		SZ4->(MsUnLock())
					
		(_cAliasPesq)->(DbSkip())
	EndDo

	If MsgYesNo("Confirma a geracao do arquivo?", "Confirma geracao")
		lRet := fGeraAux( aRegs )
		If lRet
			MsgInfo("Arquivo de envio gerado com sucesso.","Geracao do arquivo")
		Else
			MsgInfo("Falha na geracao do arquivo de envio.","Geracao do arquivo")
		EndIf
	Endif

	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif  
	RestArea(aArea)
	oBrowse:Refresh(.T.)
Return Nil


/*/{Protheus.doc} CVMSER2R
//TODO Leitura do arquivo de retorno.
@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@history 	08/11/2018, Alex Lima, Desenvolvimento inicial efetuado sem o documento de leiaute, apenas com a regra passada pelo analista TOTVS.
/*/
User Function CVMSER2R()
Local aArea 			:= GetArea()
Local cLine 			:= ""
Local cChassi 			:= ""
Local cMsgRet 			:= ""
Local cCodRet 			:= ""
Local cArq 				:= cGetFile("Documentos LS|*.LS|",OemToAnsi("Selecionar o arquivo de retorno..."),0,"C:\",.T.,GETF_LOCALHARD, .F.)
Local nHandle 			:= 0
Local nCountOk 			:= 0
Local nCountEr 			:= 0
	
	nHandle := FT_FUse(cArq)
	If nHandle = -1
		MsgInfo("Falha na leitura do arquivo.","Leitura do arquivo")
		Return
	EndIf
	
	DbSelectArea("SZ4")
	SZ4->(DbSetOrder(2)) // Z4_FILIAL + Z4_CHASSI + Z4_LOTE + Z4_ANOLOTE
	FT_FGoTop()
	While !FT_FEOF()
		cLine := ""
		cLine := FT_FReadLn()
	
		cChassi := SubString(cLine,1,17)
		If SZ4->( !DbSeek( xFilial("SZ4") + cChassi ) )
			FT_FSKIP()
			Loop
		EndIf
		
		If SZ4->Z4_CODRET == "OK"
			FT_FSKIP()
			Loop
		EndIf
		
		cMsgRet := ""
		cMsgRet := SubString(cLine,22,50)
		cCodRet := ""
		cCodRet := Iif( AllTrim(cMsgRet) == "INCLUIDO", "OK", "ER")
		
		RecLock("SZ4", .F.)
		SZ4->Z4_ARQRET 	:= Right(AllTrim(cArq), 30)
		SZ4->Z4_DTARET 	:= dDataBase
		SZ4->Z4_CODRET 	:= cCodRet
		SZ4->Z4_DESCRET := SubString(cMsgRet, 1, 100)
		SZ4->(MsUnLock())
		If cCodRet == "OK"
			nCountOK++
		ElseIf cCodRet == "ER"
			nCountEr++
		EndIf
		FT_FSKIP()
	EndDo
	
	FT_FUSE()
	DbSelectArea("SZ4")
	SZ4->(DbCloseArea())
	
	MsgInfo("Leitura efetuada com sucesso."+cEnter+cEnter+;
			"Foram processados "+ cValToChar(nCountEr) +" com <font color='red'><b>erro</b></font>."+cEnter+;
			"Foram processados "+ cValToChar(nCountOk) +" com <font color='blue'><b>sucesso</b></font>." ,"Processamento de retorno do arquivo")
	
	RestArea(aArea)
Return Nil 


/*/{Protheus.doc} CVMSER2P
//Popula o arquivo de dados SZ4, de acordo com as informaÃ§Ãµes do pergunte
@author 	Alex Lima
@since 		29/10/2018
@version 	P12
@Obs		
@History	GAP298 - Ajuste no marcar todos na geraÃ§Ã£o do SERPRO DAC 27/11/2024
					 Implementado Regua e variavel de tetorno
/*/
User Function CVMSER2P(_lRet , _oSay)
Local aArea 			:= GetArea()
Local cSql001 			:= ""
Local cAliasZ4 			:= ""
Local _lNovo 			:= .T.
Local _nLidos 			:= 0
Local _nAtualizados 	:= 0 

	_lRet		:= .F.  //inicio retorno como falso caso nÃ£o localizr 
	
	// Consulta principal
	cAliasZ4 := GetNextAlias()
	cSql001 := " "
	cSql001 += "  SELECT  SD2.D2_DOC, "
    cSql001 += "      	  SD2.D2_SERIE, "
    cSql001 += "      	  NVL(VV0.VV0_NUMPED,SD2.D2_PEDIDO) AS VV0_NUMPED, "
    cSql001 += "      	  VV1.VV1_MODVEI, "
    cSql001 += "      	  VV1.VV1_FILIAL, "
    cSql001 += "      	  NVL(VV0.VV0_OPEMOV,'0')AS VV0_OPEMOV, "
    cSql001 += "      	  VV1.VV1_NUMTRA, "
    cSql001 += "      	  VV1.VV1_CODMAR , "
    cSql001 += "      	  NVL(VVA.VVA_CHASSI,SD2.D2_NUMSERI) AS VVA_CHASSI, "
    cSql001 += "      	  CD9.CD9_CHASSI, "

    cSql001 += "      	  VV1.VV1_FABMOD, "
    cSql001 += "      	  VV1.VV1_FABMOD, "
    cSql001 += "      	  VE1.VE1_DESMAR, "
    cSql001 += "      	  VV2.VV2_DESMOD, "
    cSql001 += "      	  SA1.A1_NOME "
	cSql001 += "  FROM " + RetSqlName( "SD2" ) + " SD2  "
	//inclui a tabela CD9010 para pegar o chassi do veiculo, caso nao tenha o chassi no SD2, estava pesquisando na VV) porém existem processos que não vão para VV0
	//DAC 21/07/2026
	cSql001 += "  JOIN " + RetSqlName( "CD9" ) + " CD9"
	cSql001 += "	  ON  CD9.CD9_FILIAL 	= '"+FwXFilial("CD9")+"' "
	cSql001 += "	  AND CD9.CD9_TPMOV 	= 'S' "
	cSql001 += "	  AND CD9.CD9_SERIE 	= SD2.D2_SERIE "
	cSql001 += "	  AND CD9.CD9_DOC 		= SD2.D2_DOC "
	cSql001 += "	  AND CD9.CD9_CLIFOR 	= SD2.D2_CLIENTE "
	cSql001 += "	  AND CD9.CD9_LOJA 		= SD2.D2_LOJA "
	cSql001 += "	  AND CD9.CD9_ITEM 		= SD2.D2_ITEM "
	cSql001 += "	  AND CD9.CD9_COD 		= SD2.D2_COD "
    cSql001 += "      AND CD9.D_E_L_E_T_ = ' ' "

	cSql001 += "  JOIN " + RetSqlName( "VV1" ) + " VV1  "
    cSql001 += "      ON  VV1.VV1_FILIAL = '"+FwXFilial("VV1")+"' "
    cSql001 += "      AND VV1.VV1_CHASSI = CD9.CD9_CHASSI "
    cSql001 += "      AND VV1.D_E_L_E_T_ = ' ' "
	cSql001 += "  JOIN " + RetSqlName( "VE1" ) + " VE1  "
    cSql001 += "      ON  VE1.VE1_FILIAL = '"+FwXFilial("VE1")+"' "
    cSql001 += "      AND VE1.VE1_CODMAR = VV1.VV1_CODMAR  "
    cSql001 += "      AND VE1.D_E_L_E_T_ = ' ' "
	cSql001 += "  JOIN " + RetSqlName( "VV2" ) + " VV2  "
    cSql001 += "      ON  VV2.VV2_FILIAL = '"+FwXFilial("VV2")+"' "
    cSql001 += "      AND VV2.VV2_CODMAR = VV1.VV1_CODMAR  "
    cSql001 += "      AND VV2.VV2_MODVEI = VV1.VV1_MODVEI  "
    cSql001 += "      AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD  "
    cSql001 += "      AND VV2.D_E_L_E_T_ = ' ' "
	cSql001 += "  JOIN " + RetSqlName( "SA1" ) + " SA1  "
    cSql001 += "      ON  SA1.A1_FILIAL  = '"+FwXFilial("SA1")+"' "
    cSql001 += "      AND SA1.A1_COD     = SD2.D2_CLIENTE  "
    cSql001 += "      AND SA1.A1_LOJA    = SD2.D2_LOJA  "
    cSql001 += "      AND SA1.D_E_L_E_T_ = ' ' "
	cSql001 += "  LEFT JOIN " + RetSqlName( "VV0" ) + " VV0  "
    cSql001 += "      ON  VV0.VV0_FILIAL = '"+FwXFilial("VV0")+"' "
    cSql001 += "      AND VV0.VV0_NUMPED = SD2.D2_PEDIDO "
    cSql001 += "      AND VV0.D_E_L_E_T_ = ' ' "
	cSql001 += "  LEFT JOIN " + RetSqlName( "VVA" ) + " VVA  "
    cSql001 += "      ON  VVA.VVA_FILIAL  = '"+FwXFilial("VVA")+"' "
    cSql001 += "      AND VVA.VVA_NUMTRA  = VV0.VV0_NUMTRA  "
    cSql001 += "      AND VVA.D_E_L_E_T_ = ' ' "
	cSql001 += "  WHERE SD2.D_E_L_E_T_ 	= ' '  "
    cSql001 += "      AND  SD2.D2_FILIAL = '"+FwXFilial("SD2")+"' "
    cSql001 += "      AND SD2.D2_GRUPO 	= 'VEIA'   "
    cSql001 += "      AND SD2.D2_EMISSAO BETWEEN '" + DToS( MV_PAR01 ) + "' AND '" + DToS( MV_PAR02 ) + "'   "
	If !Empty(MV_PAR03)     
        cSql001 += "      AND VV1.VV1_CODMAR = '" + AllTrim( MV_PAR03 ) + "' "
	EndIf
	
	//memowrite('C:\temp\consulta.sql',cSql001)

	DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cSql001),cAliasZ4,.F.,.T.)

	If (cAliasZ4)->(EoF())
		MsgInfo("Nao foram encontradas informacoes com os filtros informados. Por favor, revise os filtros.", "Sem novas informacoes")
		Return nIL
	EndIf
	
	DbSelectArea("SZ4")
	SZ4->(dbSetOrder(2))       // Z4_FILIAL + Z4_CHASSI + Z4_LOTE + Z4_ANOLOTE
	DbSelectArea(cAliasZ4)
	(cAliasZ4)->(DbGoTop())
	_lRet			:= .T.    //indica que ira processar algum registro 
	_nLidos 		:= 0
	_nAtualizados 	:= 0 
	While (cAliasZ4)->(!Eof())
		_nLidos ++
		_oSay:SetText("Verificando - Reg Lidos "+StrZero(_nLidos,7)+ " Reg Atualizados "+StrZero(_nAtualizados,7))
		ProcessMessage()

		cChassi := " "
		//cChassi := PadR( (cAliasZ4)->VVA_CHASSI, TamSx3("Z4_CHASSI")[1] )
		cChassi := PadR( (cAliasZ4)->CD9_CHASSI, TamSx3("Z4_CHASSI")[1] )

		If	AllTrim( cChassi ) == " "
			(cAliasZ4)->( DbSkip() )
			Loop
		EndIf
		If SZ4->( DbSeek( xFilial("SZ4") + cChassi ) ) .And. SZ4->Z4_CODRET == "OK"
			(cAliasZ4)->( DbSkip() )
			Loop
		EndIf
		_nAtualizados ++
		_lNovo := SZ4->( !DbSeek( xFilial("SZ4") + cChassi ) )
		//para alteracao validar se esta com referencia OK
		If If(!_lNovo,AllTrim(SZ4->Z4_CODRET) <> "OK",.T.)
			RecLock("SZ4", _lNovo)
			SZ4->Z4_FILIAL := xFilial("SZ4")
			SZ4->Z4_CHASSI := (cAliasZ4)->CD9_CHASSI	//VVA_CHASSI DAC 21/07/2026
			SZ4->Z4_OPEMOV := Iif( (cAliasZ4)->VV0_OPEMOV == "2", "4", "0" )		//0=Venda;1=Simulacao;2=Transferencia;3=Remessa;4=Devolucao;5=Consignado;6=Ret Remessa;7=Ret Consignado;8=Venda Futura   
			SZ4->Z4_VEIC   := (cAliasZ4)->VE1_DESMAR    //(cAliasZ4)->VV0_DESMAR
			SZ4->Z4_MODELO := (cAliasZ4)->VV1_MODVEI	//VV0_MODVEI DAC 21/07/2026
			SZ4->Z4_DESCRI := (cAliasZ4)->VV2_DESMOD    //(cAliasZ4)->VV0_DESMOD
			SZ4->Z4_CODMAR := (cAliasZ4)->VV1_CODMAR	//VVA_CODMAR DAC 21/07/2026
			SZ4->Z4_ANOFAB := SubStr( (cAliasZ4)->VV1_FABMOD, 1, 4)   //SubStr( (cAliasZ4)->VV0_FABMOD, 1, 4) 
			SZ4->Z4_ANOMOD := SubStr( (cAliasZ4)->VV1_FABMOD, 1, 4)   //SubStr( (cAliasZ4)->VV0_FABMOD, 5, 4)
			SZ4->(MsUnlock())
		EndIf
	    (cAliasZ4)->(DbSkip())
	EndDo
	
	(cAliasZ4)->( DbCloseArea() )
	DbSelectArea("SZ4")
	SZ4->(DbCloseArea())
	RestArea(aArea)

Return


/*/{Protheus.doc} CriaSx1
//TODO Cria grupo de perguntas, caso não exista.
//aAdd(aReg,{cPerg,"05","Modelo      ","mv_ch5","C", 03,0,0,"G","","mv_par05","","","","","","","","","","","","","","","VV2"})
//aAdd(aReg,{cPerg,"06","Ano Fab/Modelo","mv_ch6","C", 09,0,0,"G","","mv_par06","","","","","","","","","","","","","","","","","","","@R 9999-9999"})

@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@type 		function
/*/

/*Static Function CriaSx1()
Local aAreaAnt 	:= GetArea()
Local aAreaSX1 	:= SX1->(GetArea())
Local nY 		:= 0
Local nJ 		:= 0
Local aReg 		:= {}
	
	aAdd(aReg,{cPerg,"01","Data Inicial  ","mv_ch1","D", 08,0,0,"G","","mv_par01","","","","","","","","","","","","","","",""})
	aAdd(aReg,{cPerg,"02","Data Final    ","mv_ch2","D", 08,0,0,"G","(mv_par02>=mv_par01)","mv_par02","","","","","","","","","","","","","","",""})
	aAdd(aReg,{cPerg,"03","Marca         ","mv_ch3","C", 03,0,0,"G","","mv_par03","","","","","","","","","","","","","","","VE1_A"})

	aAdd(aReg,{cPerg,"04","Importar CSV	 ","mv_ch4","N", 01,0,0,"C","","mv_par04","Sim","","","","","Não","","","","","","","","",""})
	aAdd(aReg,{"X1_GRUPO","X1_ORDEM","X1_PERGUNT","X1_VARIAVL","X1_TIPO","X1_TAMANHO","X1_DECIMAL","X1_PRESEL","X1_GSC","X1_VALID","X1_VAR01","X1_DEF01","X1_CNT01","X1_VAR02","X1_DEF02","X1_CNT02","X1_VAR03","X1_DEF03","X1_CNT03","X1_VAR04","X1_DEF04","X1_CNT04","X1_VAR05","X1_DEF05","X1_CNT05","X1_F3","X1_PYME","X1_GRPSXG","X1_HELP","X1_PICTURE"})
	
	DbSelectArea("SX1")
	DbSetOrder(1)
	For ny := 1 To Len(aReg) - 1
		If !DbSeek( PadR( aReg[ny,1], 10) + aReg[ny,2])
			RecLock("SX1", .T.)
			For nJ := 1 To Len(aReg[ny])
				FieldPut( FieldPos( aReg[Len( aReg)][nJ] ), aReg[ny,nJ] )
			Next nJ
			MsUnlock()
		EndIf
	Next ny	
	
	RestArea(aAreaSX1)
	RestArea(aAreaAnt)

Return Nil*/



/*/{Protheus.doc} fGeraAux
//TODO Executa a leitura dos itens selecionados e faz a geraÃ§Ã£o do arquivo
@author 	Alex Lima
@since 		28/10/2018
@version 	P12
@param 		aRegs, array, Array com os itens a serem gerados
@type 		function
/*/
Static Function fGeraAux( aRegs )
Local aArea 			:= GetArea()
Local cRegITP 			:= " "
Local cRegVF1 			:= " "
Local cRegVF2 			:= " "
Local cRegFTP 			:= " "
Local cNumLot 			:= " "
//Local cMesFab 			:= " "	
Local cModVei           := " "
Local cArqDir 			:= cGetFile("Documentos LS|*.LS|LE|*.LE",OemToAnsi("Selecionar o diretorio para geracao..."),0,"C:\",.T.,GETF_LOCALHARD+GETF_RETDIRECTORY, .F.)
Local cArqName 			:= ""
Local cArqAmb 			:= SuperGetMv("CAOA_VEI01", .F., "HO", "")
Local nXi 				:= 0
Local nContReg 			:= 0
Local nHandle 			:= 0
Local lRet 				:= .F.
//Local lBuild 			:= .F.
Local cQuery 			:=	""
Local cTmpAlias			:= GetNextAlias()
Local aOriArea			:= {}
Local lVV0 				:= .T.
//Local lVVA 				:= .T.
Local _cTpVeiculo     	:= AllTrim(SuperGetMV( "CAOA_VEI02" , ,"23;14" ))   //Tipo de VeÃ­culos que sÃ£o conjugados    GAP131  Tratamento no arquivo SERPRO para caminhÃµes HR e HD    
Local _cTipoCarroc     	:= AllTrim(SuperGetMV( "CAOA_VEI03" , ,"194" ))   //Tipo de carrocerias     GAP131  Tratamento no arquivo SERPRO para caminhÃµes HR e HD    
Local _cTipoMontgem		:= ""
Local _cAno 	
Local _cChave 
Local _cRet
Local _cCliCod 
Local _cCliLoja
//Local _cForCod 
//Local _cForLoja
Local _oCliente
	/*
	// Verifica a Build
	lBuild := GetBuild( .T. ) >= "7.00.131227A-20141119"
	If lBuild
		OpenSm0( cEmpAnt, .T.)
	Else
		DbSelectArea("SM0")
	EndIf
	*/

	OpenSm0( cEmpAnt, .T.)
	cNumLot := GetSxeNum("SZ4", "Z4_LOTE", "Z4_LOTE" + Str( Year(dDataBase) ), 3 )
	cArqName += "K3244.K29822" 		// K3244.K29822 = Constante indicando DSN de entrada
	cArqName += cArqAmb 			// aa = ambiente de processamento: PR (produÃ§Ã£o) ou HO (homologaÃ§Ã£o)
	cArqName += "."+"M" 			// M = Fixo identificaÃ§Ã£o do CÃ³digo Cliente da Montadora
	cArqName += "AN31" 				// cccc = cÃ³digo de cliente (valor tabelado*)
	cArqName += "."+"L" 			// L = Fixo identificaÃ§Ã£o de Lote
	cArqName += cValToChar(cNumLot) // lllll = numero de lote (5 posiÃ§Ãµes)
	cArqName += "."+"LE" 			// LE = constante indicando lote de entrada.
	
	nHandle := FCreate(cArqDir + cArqName)
	If nHandle < 0
		MSGINFO( "Nao foi possiï¿½vel localizar o arquivo!!! ", "[CVMSER01] - Atencao" )
		lRet := .F.
		Return lRet
	EndIf
	
	// ITP - CABECALHO DO ARQUIVO (COM O LOTE)
	cRegITP := ""
	cRegITP += "ITP" 										// 001 a 003: IDENTIFICAÇÃO DO REGISTRO <ITP>
	/* falta definicao de onde vem este campo*/
	cRegITP += "000" 										// 004 a 006: NÚMERO DA TRASAÇÃO DE COMUNICAÇÃO <não definido>
	cRegITP += "02" 										// 007 a 008: NÚMERO DA VERSÃO DO LAY-OUT <02 (Obrigatório)>
	cRegITP += cNumLot 										// 009 a 013: NÚMERO DO LOTE <SZ4->Z4_LOTE> 
	cRegITP += DToS(dDataBase) +""+ StrTran(Time(),":","") 	// 014 a 027: IDENTIFICAÇÃO DA GERAÇÃO DO MOVIMENTO <AAAAMMDDHHNNSS>
	cRegITP += SM0->M0_CGC 									// 028 a 041: IDENTIFICAÇÃO DO TRANSMISSOR NA COMUNICAÇÃO
	cRegITP += "33683111000107" 							// 042 a 055: IDENTIFICAÇÃO DO RECEPTOR NA COMUNICAÇÃO
	/* falta definicao de onde vem este campo*/
	cRegITP += PadR("95P",06) 								// 056 a 061: CÓDIGO INTERNO DO TRANSMISSOR <Código da Montadora conforme tabela do DENATRAN >
	/* falta definicao de onde vem este campo*/
	cRegITP += Space(08) 									// 062 a 069: CÓDIGO INTERNO DO RECEPTOR (código do SERPRO no cliente)
	/* falta definicao de onde vem este campo*/
	cRegITP += PadR("AN31",04) 								// 070 a 073: CÓDIGO INTERNO DO CLIENTE < Código Cliente da Montadora, conforme tabela do DENATRAN (Obs. As Montadoras deverão solicitar este código ao DENATRAN) >
	cRegITP += Space(80) 									// 074 a 153: ESPAÇO (FILLER) <Brancos>

	cRegITP += cEnter
	nContReg += 1
	FWrite(nHandle, cRegITP )
	
	SF2->(dbSetOrder(1))
	DbSelectArea("SZ4")
	SZ4->(DbSetOrder(2)) // Z4_FILIAL + Z4_CHASSI + Z4_LOTE + Z4_ANOLOTE
	
	DbSelectArea("VVA")
	VVA->(DbSetOrder(2)) // VVA_FILIAL + VVA_CHASSI + VVA_NUMTRA
	
	DbSelectArea("VV0")
	VV0->(DbSetOrder(1)) // VV0_FILIAL + VV0_NUMTRA

	DbSelectArea("VV1")
	VV1->(DbSetOrder(2)) // VV1_FILIAL + VV1_CHASSI
	
	DbSelectArea("VV2")
	VV2->(DbSetOrder(1)) // VV2_FILIAL + VV2_CODMAR + VV2_MODVEI + VV2_SEGMOD

	DbSelectArea("VVC")
	VVC->(DbSetOrder(1)) // VVC_FILIAL + VVC_CODMAR + VVC_CORVEI

	DbSelectArea("VVE")
	VVE->(DbSetOrder(1)) // VVE_FILIAL + VVE_ESPVEI

	DbSelectArea("VE1")
	VE1->(DbSetOrder(1)) // VE1_FILIAL + VE1_CODMAR
	
	DbSelectArea("VVF")
	VVF->(DbSetOrder(1)) // VVF_FILIAL + VVF_TRACPA

	DbSelectArea("SA1")
	SA1->(DbSetOrder(1)) // A1_FILIAL + A1_COD + A1_LOJA

	DbSelectArea("SD1")
	SD1->(DbSetOrder(1)) // D1_FILIAL + D1_DOC + D1_SERIE + D1_FORNECE + D1_LOJA
		
	DbSelectArea("SA2")
	SA2->(DbSetOrder(1)) // A2_FILIAL + A2_COD + A2_LOJA

	DbSelectArea("SW6")
	SW6->(DbSetOrder(1)) // W2_FILIAL + W6_HAWB   
	
	// VF1 - DETALHES DO VEICULO (PARTE 1)

	For nXi := 1 To Len(aRegs)
		/*
		cQuery :=  " SELECT * FROM " + RetSqlName("SD2") 
        cQuery +=  " WHERE D_E_L_E_T_ = ' '
        cQuery +=  "   AND D2_FILIAL = '" 	+ xFilial("SD2") + "' "
        cQuery +=  "   AND D2_NUMSERI = '" 	+ aRegs[nXi][02] + "' "
		*/
		cQuery :=  " SELECT * FROM " + RetSqlName("CD9") + " CD9 "
        cQuery +=  " WHERE CD9.D_E_L_E_T_ = ' '"
        cQuery +=  "  	AND CD9.CD9_FILIAL = '" 	+ xFilial("CD9") + "' "
        cQuery +=  "   	AND CD9.CD9_CHASSI = '" 	+ AllTrim(aRegs[nXi][02]) + "' "
        cQuery +=  "  	AND CD9_TPMOV = 'S' "    //Incluido GAP699
        cQuery +=  " ORDER BY CD9.R_E_C_N_O_ DESC " 
        cQuery +=  " FETCH FIRST 1 ROW ONLY "		

		If Select( cTmpAlias ) <> 0 ; ( cTmpAlias )->( DbCloseArea() ) ; EndIf
		DbUseArea(.T. , "TOPCONN" , TcGenQry( ,,cQuery ) , cTmpAlias , .F. , .T. )
		//Atualizar status mesno que nao achou para nao retornar na proxima selecao DAC 23/02/2024
		If ( cTmpAlias )->(Eof())
			If 	aRegs[nXi,05] > 0
				SZ4->( DbGoto(aRegs[nXi,05]) )
				RecLock("SZ4", .F.)
				SZ4->Z4_MARKBR 	:= "  "
				SZ4->(MsUnLock())
			EndIf
			Loop
		EndIf
		/*
		If !VVA->( DbSeek( xFilial("VVA") + aRegs[nXi][02] ) )
			//Loop
			lVVA := .F.
		else
			lVVA := .T.
		EndIf
		*/


		If !VV1->( DbSeek( xFilial("VV1") + aRegs[nXi][02] ) )
			Loop
		EndIf
		If !VV0->( DbSeek( xFilial("VV0") + VV1->VV1_NUMTRA ) )
			lVV0 := .F.
			//Loop
		else
			lVV0 := .T.
		EndIf
		If !VV2->( DbSeek( xFilial("VV2") + VV1->( VV1_CODMAR + VV1_MODVEI + VV1_SEGMOD) ) )
			Loop
		EndIf          

		//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
		lVV0 := .F.   //priorizar CD9  como valida existencia SD9  e os codigos do cliente e NF s�o diferentes                       
		
		//If VVF->( DbSeek( xFilial("VVF") + VV1->VV1_TRACPA ) ) 
			//cMesFab := SUBSTR(DTOS(VVF->VVF_DATFAB),5,2)
		//EndIf                                   
		if lVV0
			//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
			//Garantir a formatacao	
			//cCliente := VV0->(VV0_CODCLI + VV0_LOJA)
			//cFornece := VV0->(VV0_CODCLI + VV0_LOJA)
			_cCliCod 	:= AvKey(VV0->VV0_CODCLI	,"A1_COD")
			_cCliLoja 	:= AvKey(VV0->VV0_LOJA		,"A1_LOJA")
			/* comentada pois n�o vejo uso do codigo fornecedor DAC 27/10/2026
			_cForCod 	:= AvKey((cTmpAlias )->VV0_CODCLI	,"A2_COD")
			_cForLoja	:= AvKey((cTmpAlias )->VV0_LOJA		,"A2_LOJA")
			*/
			//cNf := VV0->VV0_NUMNFI + VV0->VV0_SERNFI + VV0->VV0_CODCLI + VV0->VV0_LOJA
			cNf := AvKey(VV0->VV0_NUMNFI	, "F2_DOC")
			cNf += AvKey(VV0->VV0_SERNFI	, "F2_SERIE")   
            cNf += AvKey(VV0->VV0_CODCLI	, "F2_CLIENTE") 
            cNf += AvKey(VV0->VV0_LOJA		, "F2_LOJA") 			

			//Final altea��o
		Else
			/*cCliente := (cTmpAlias )->( D2_CLIENTE + D2_LOJA ) 
			cFornece := (cTmpAlias )->( D2_CLIENTE + D2_LOJA ) 
			cNf := (cTmpAlias )->( D2_DOC + D2_SERIE + D2_CLIENTE + D2_LOJA ) 
			*/

			//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
			//Garantir a formatacao	
			//cCliente := (cTmpAlias )->( CD9_CLIFOR + CD9_LOJA ) 
			//cFornece := (cTmpAlias )->( CD9_CLIFOR + CD9_LOJA ) 
			_cCliCod 	:= AvKey((cTmpAlias )->CD9_CLIFOR	,"A1_COD")
			_cCliLoja 	:= AvKey((cTmpAlias )->CD9_LOJA		,"A1_LOJA")
			/* comentada pois n�o vejo uso do codigo fornecedor DAC 27/10/2026
			_cForCod 	:= AvKey((cTmpAlias )->CD9_CLIFOR	,"A2_COD")
			_cForLoja	:= AvKey((cTmpAlias )->CD9_LOJA		,"A2_LOJA")
			*/
			//cNf := (cTmpAlias )->( CD9_DOC + CD9_SERIE + CD9_CLIFOR + CD9_LOJA ) 
			cNf := AvKey((cTmpAlias)->CD9_DOC		, "F2_DOC")
			cNf += AvKey((cTmpAlias)->CD9_SERIE		, "F2_SERIE")   
            cNf += AvKey((cTmpAlias)->CD9_CLIFOR	, "F2_CLIENTE") 
            cNf += AvKey((cTmpAlias)->CD9_LOJA		, "F2_LOJA") 			

			//Final altera��o
		Endif          
		//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
		//N�o esta utilizando VVF e guarda numero da nota em cNF		
		//SD1->( DbSeek( xFilial("SD1") + VVF->VVF_NUMNFI + VVF->VVF_SERNFI + VVF->VVF_CODFOR + VVF->VVF_LOJA ) ) 

		/*GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
		Foram tratados de forma diferente  n�o est�o sendo utilizados
		SD1->( DbSeek( xFilial("SD1") + cNf ) ) 
		SW6->( DbSeek( xFilial("SW6") + SD1->D1_CONHEC ) )   //VVF->(VVF_CODCLI + VV0_LOJA) ) )
		*/
		//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
		//Criar uma Valida��o para caso n�o encontro os dados no cadastro de Clientes 
		//SA1->( DbSeek( xFilial("SA1") + cCliente ) )
		//SA2->( DbSeek( xFilial("SA2") + cCliente ) )
 		_oCliente := ZPrcCliente(_cCliCod, _cCliLoja)
		//Significa que n�o encontrou codigos
        If !_oCliente:HasProperty("cgc")
			FWAlertInfo("Nao foi possivel localizar cliente para tabela CD9, Processo sera Encerrado", "ATENCAO")
			lRet := .F. 
			Return lRet
		Endif 

		VVC->( DbSeek( xFilial("VVC") + VV1->(VV1_CODMAR + VV1_CORVEI) ) )
		VVE->( DbSeek( xFilial("VVE") + VV2->VV2_ESPVEI ) )
		VE1->( DbSeek( xFilial("VV1") + VV2->VV2_CODMAR ) )
		SF2->( DBSetOrder(1) )
		SF2->( dbSeek( xFilial("SF2") + cNF ))
		cRegVF1 := ""
		cRegVF1 += "VF1" 										// 001 a 003: IDENTIFICAÇÃO DO REGISTRO <VF1>
		cRegVF1 += PadR(VV1->VV1_CHASSI,17) 					// 004 a 020: IDENTIFICAÇÃO DO VEÝCULO <VIN (Número do Chassi)>
		/*Quando n�o remarcado?*/
		cRegVF1 += "N" 											// 021 a 021: CÓDIGO DE SITUAÇÃO DO VIN <N  Normal/ R  Remarcado>
		/*Quando n�o exclusao?*/
		cAltera := IIf( AllTrim(SZ4->Z4_ARQRET) == "", "1", "2") 
		/*Quando n�o alteracao ou exclusao*/
		cRegVF1 += PadR(cAltera,01)								// 022 a 022: CÓDIGO DE ATUALIZAÇÃO <1  Inclusão/ 2  Alteração/ 3  Exclusão>
		/*O que seria?*/
		//GAP131  Tratamento no arquivo SERPRO para caminhoes HR e HD
		If !Empty(VV2->VV2_TIPVEI)  .And. AllTrim(VV2->VV2_TIPVEI) $ _cTpVeiculo 
			_cTipoMontgem := "2"
		Else
			_cTipoMontgem := "1"
		Endif	
		//cRegVF1 += "1" 										// 023 a 023: TIPO DE MONTAGEM <1  Completa/ 2  Incompleta>
		//cModVei := Str( Val(VV2->VV2_TIPREN))
		//cModVei += Str( Val(VE1->VE1_MAREDI))
		//cModVei += Str( Val(VVE->VVE_ESPREN))
		//cModVei += PadR(VV2->VV2_CARREN,03)'
		//Campo COMVEI = 0=Gasolina;1=Alcohol;2=Diesel;3=Gas Natural;4=Alcool/Gasolina;5=Alcool/Gasolina/GNV;9=Sin Combustible                           
		//cRegVF1 += PadR(VV1->VV1_COMVEI,02) 					// 057 a 058: CÓDIGO DO TIPO DE COMBUSTIVEL <Código do Combustível do veículo, conforme Tabela DENATRAN>

		cRegVF1 += _cTipoMontgem 								// 023 a 023: TIPO DE MONTAGEM <1  Completa/ 2  Incompleta>
		cRegVF1 += PadR(VVC->VVC_GRUCOR,02) 					// 024 a 025: CÓDIGO DA COR PREDOMINANTE <Código de Cor conforme Tabela DENATRAN>
		cRegVF1 += PadR(VV2->VV2_TIPVEI,02) 					// 026 a 027: CÓDIGO DO TIPO DE VEÝCULO <Código de Tipo de Veículo conforme Tabela DENATRAN>
		cRegVF1 += StrZero(Val(VVE->VVE_ESPREN),02) 			// 028 a 029: CÓDIGO DA ESPECIE DO VEÝCULO <Código da Espécie de Veículo conforme Tabela DENATRAN>
		cModVei := " "
		cModVei := VV2->VV2_MODFAB
		cRegVF1 += PadR(cModVei,06)//PadR(VV2_MODFAB,06) 		// 030 a 035: CÓDIGO DA MARCA/MODELO <Código da Marca /Modelo do Veículo conforme Tabela DENATRAN>  PadR(cModVei,06)
		cRegVF1 += PadR(VV1->VV1_NUMMOT,21) 					// 036 a 056: NÚMERO DO MOTOR DO VEÝCULO <Número gravado no Motor do veículo>

		DO CASE 
		    Case VV1->VV1_COMVEI == '0'
		        cRegVF1 += '02'
		    Case VV1->VV1_COMVEI == '1'
		        cRegVF1 += '01'
		    Case VV1->VV1_COMVEI == '2'
		        cRegVF1 += '03'
		    Case VV1->VV1_COMVEI == '3'
		        cRegVF1 += '15'
		    Case VV1->VV1_COMVEI == '4'
		        cRegVF1 += '16'
		    Case VV1->VV1_COMVEI == '5'
		        cRegVF1 += '17'
		    Case VV1->VV1_COMVEI == '9'
		        cRegVF1 += 'XX'
		    Case VV1->VV1_COMVEI == 'D'
		        cRegVF1 += '07'
			Case VV1->VV1_COMVEI == 'K'
				cRegVF1 += '18'
			Case VV1->VV1_COMVEI == 'L'
				cRegVF1 += '19'
		EndCase

		//GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento 	- DAC 27/10/2026
		//cRegVF1 += PadR(SA1->A1_EST,02) 						// 059 a 060: CÓDIGO DO ESTADO DE DESTINO <Sigla da Unidade da Federação do faturado>
		//cCliTip := Iif( SA1->A1_PESSOA == "F", "1", "2" )
		cRegVF1 += PadR(_oCliente["uf"],02) 						// 059 a 060: CÓDIGO DO ESTADO DE DESTINO <Sigla da Unidade da Federação do faturado>
		cCliTip := Iif( _oCliente["pessoa"] == "F", "1", "2" )
		cRegVF1 += PadR(cCliTip,01) 							// 061 a 051: CÓDIGO DO TIPO DE CADASTRO DO FATURADO <1  CPF/ 2  CGC>
		//cRegVF1 += PadR(SA1->A1_CGC,14) 						// 062 a 075: NÚMERO DE CADASTRO DO FATURADO <Número do CPF ou CGC do Faturado>
		cRegVF1 += PadR(_oCliente["cgc"],14) 						// 062 a 075: NÚMERO DE CADASTRO DO FATURADO <Número do CPF ou CGC do Faturado>

		cRegVF1 += StrZero(0,2) 								// 076 a 077: CÓDIGO RESTRIÇÃO SOBRE O VEÝCULO <Código de Restrição do veículo, conforme Tabela DENATRAN> "00" sem restrição 
		cRegVF1 += PadR(SubStr(SUBSTR(DTOS(SF2->F2_EMISSAO),5,2),1,2),02) // VVF->VVF_DATFAB078 a 079: MÊS DE FABRICAÇÃO DO VEICULO <Mês de Fabricação do veículo>  VV1->VV1_FABMES
		cRegVF1 += PadR(SubStr(VV1->VV1_FABMOD,1,4),04) 		// 080 a 083: ANO DE FABRICAÇÃO DO VEÝCULO <Ano de Fabricação do veículo>
		cRegVF1 += PadR(SubStr(VV1->VV1_FABMOD,5,4),04) 		// 084 a 087: ANO/MODELO DO VEÝCULO <Ano/Modelo do veículo>
		cRegVF1 += StrZero(VV2->VV2_POTMOT,03) 					// 088 a 090: QUANTIDADE DE POTÊNCIA <Potência do Motor>
		cRegVF1 += PadR("C",01) 								// 091 a 091: UNIDADE DE POTÊNCIA <Unidade em que potência do veículo foi expressa (Hp/Cv)>
		//cRegVF1 += StrZero(VV1->VV1_CILMOT,04) 				// 092 a 095: NÚMERO DE CILINDRADAS DO VEÝCULO <Número de Cilindradas de Ciclomotores, Motonetas, Motocicletas, Triciclos e Quadriciclos (Tipos de Veículo = 02, 03, 04, 05 e 21)
		cRegVF1 += StrZero(VV2->VV2_CILMOT,04) 					// 092 a 095: NÚMERO DE CILINDRADAS DO VEÝCULO <Número de Cilindradas de Ciclomotores, Motonetas, Motocicletas, Triciclos e Quadriciclos (Tipos de Veículo = 02, 03, 04, 05 e 21)

		aOriArea := GetArea()
		cQuery := ""
		cQuery += " SELECT	VV1_CHASSI	,														"+(Chr(13)+Chr(10))
		cQuery += " 		W6_DI_NUM	,														"+(Chr(13)+Chr(10))
		cQuery += " 		W6_DTREG_D															"+(Chr(13)+Chr(10))
		cQuery += " FROM "+RetSqlName("VV1")+" VV1 												"+(Chr(13)+Chr(10))
		cQuery += " 	LEFT JOIN																"+(Chr(13)+Chr(10))
		cQuery += " 	"+RetSqlName("SWN")+" SWN ON '"+xFilial("SWN")+"' = SWN.WN_FILIAL		"+(Chr(13)+Chr(10))
		cQuery += " 								AND	VV1_CHASSI		  = SWN.WN_XVIN			"+(Chr(13)+Chr(10))
		cQuery += " 								AND VV1.D_E_L_E_T_	  = SWN.D_E_L_E_T_		"+(Chr(13)+Chr(10))
		cQuery += " 	LEFT JOIN																"+(Chr(13)+Chr(10))
		cQuery += " 	"+RetSqlName("SW6")+" SW6 ON '"+xFilial("SW6")+"' = SW6.W6_FILIAL		"+(Chr(13)+Chr(10))
		cQuery += " 								AND SWN.WN_HAWB		  = SW6.W6_HAWB			"+(Chr(13)+Chr(10))
		cQuery += " 								AND SWN.D_E_L_E_T_	  = SW6.D_E_L_E_T_		"+(Chr(13)+Chr(10))
		cQuery += " WHERE	VV1_FILIAL		= '"+xFilial("VV1")+"'								"+(Chr(13)+Chr(10))
		cQuery += " 	AND VV1_CHASSI		= '"+VV1->VV1_CHASSI+"'								"+(Chr(13)+Chr(10))
		cQuery += " 	AND VV1.D_E_L_E_T_	= ' '												"+(Chr(13)+Chr(10))

		If Select(cTmpAlias) <> 0 ; (cTmpAlias)->(DbCloseArea()) ; EndIf
		DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cTmpAlias,.F.,.T.)
        //IF !Empty(VV1->VV1_DI)
			//cRegVF1 += StrZero(VAL(VV1->VV1_DI),10)				// 096 a 105: NÚMERO DA DI <Número da Declaração de Importação>
			/*
			cRegVF1 += VV1->VV1_DI                  				// 096 a 105: NÃMERO DA DI <NÃºmero da DeclaraÃ§Ã£o de ImportaÃ§Ã£o>
			cRegVF1 += SUBSTR(DTOS(VV1->VV1_DTDI),7,2)+SUBSTR(DTOS(VV1->VV1_DTDI),5,2)+SUBSTR(DTOS(VV1->VV1_DTDI),1,4)// 106 a 113: DATA DE DESEMBARAÃO DA DI <Data de DesembaraÃ§o da DI, no formato DDMMAAAA, onde: DD = dia, MM = mÃªs, AAAA = ano.>
			*/
			//cRegVF1 += StrZero(VAL(SW6->W6_DI_NUM),10)				// 096 a 105: NÚMERO DA DI <Número da Declaração de Importação>
			//cRegVF1 += SUBSTR(DTOS(SW6->W6_DTREG_D),7,2)+SUBSTR(DTOS(SW6->W6_DTREG_D),5,2)+SUBSTR(DTOS(SW6->W6_DTREG_D),1,4)// 106 a 113: DATA DE DESEMBARAÇO DA DI <Data de Desembaraço da DI, no formato DDMMAAAA, onde: DD = dia, MM = mês, AAAA = ano.>

		IF (cTmpAlias)->(!Eof()) .And. !Empty(Alltrim((cTmpAlias)->W6_DI_NUM))
		    _cAno    := SUBSTR((cTmpAlias)->W6_DI_NUM,1,2)
			_cChave  := _cAno+"BR"  //26BR
            IF SUBSTR((cTmpAlias)->W6_DI_NUM,1,4) = _cChave
				_cRet := ZLocDIEqui(_cChave, (cTmpAlias)->W6_DI_NUM)   //GAP667 -  Altera��o regra NUM_DI no SERPRO

				If !Empty(_cRet)
                	cRegVF1 += Alltrim(_cRet)
				Else 
    				cRegVF1 += Substr((cTmpAlias)->W6_DI_NUM ,1,10)    	// 096 a 105: NUMERO DA DI <Numero da Declaracao de Importacao>
				Endif 	
            Else
    			cRegVF1 += Substr((cTmpAlias)->W6_DI_NUM ,1,10)    	// 096 a 105: NUMERO DA DI <Numero da Declaracao de Importacao>
            EndIf

			cRegVF1 += SUBSTR((cTmpAlias)->W6_DTREG_D,7,2)+SUBSTR((cTmpAlias)->W6_DTREG_D,5,2)+SUBSTR((cTmpAlias)->W6_DTREG_D,1,4)// 106 a 113: DATA DE DESEMBARAÇO DA DI <Data de Desembaraço da DI, no formato DDMMAAAA, onde: DD = dia, MM = mês, AAAA = ano.>
        Else
			cRegVF1 += '000000000000000000'
        EndIF
		If Select(cTmpAlias) <> 0 ; (cTmpAlias)->(DbCloseArea()) ; EndIf
		RestArea(aOriArea)

		cRegVF1 += '7276001'// Fixo conforme orientacao CAOA Substr(W6_LOCALN,1,7)// 114 a 120: CODIGO DA UNIDADE LOCAL DA SRF <Código da Unidade Local do Desembaraço Aduaneiro>
		cRegVF1 += IIF(VV1->VV1_DISCAT=='0','N','S')             // 121 a 121: DISPENSA DE CAT <Indica se o veículo tem dispensa de Certificação de Adequação à Legislação de Trânsito. Em caso de dispensa, preencher com S. Caso contrario, preencher  N. > 
		cRegVF1 += SPACE(20) //VV1->VV1_SIMRAV					 // 122 a 141: SIMRAV ID <Código de Identificação SIMRAV> 
		cRegVF1 += StrZero(VV2->VV2_LCVM,05)					// 142 a 146: LCVM <Número da Licença para Uso da Configuração de Veículo ou Motor. Campo não obrigatório.>
		cRegVF1 += Space(12) 									// 147 a 153: ESPAÇO (FILLER) <Brancos>
		cRegVF1 += cEnter
		nContReg += 1
		FWrite(nHandle, cRegVF1 )
	
		// VF2 - DETALHES DO VEICULO (PARTE 2)
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_CAPTRA/1000,2))),".",""),5,"0")					// 004 a 008: CAPACIDADE MAXIMA DE TRAÇÃO <Quantidade máxima de tração expressa em toneladas. Duas casas decimais: NNN,NN toneladas>
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_CAPTRA * 0.001,2))),".",""),5,"0")					// 004 a 008: CAPACIDADE MAXIMA DE TRAÇÃO <Quantidade máxima de tração expressa em toneladas. Duas casas decimais: NNN,NN toneladas>
		/* falta definição de onde vem este campo*/
		//GAP131  Tratamento no arquivo SERPRO para caminhões HR e HD
		//cRegVF2 += PadR(VV2->VV2_CARREN,03) 					// 030 a 032: CÓDIGO DO TIPO DE CARROCERIA <Código de tipo de Carroceria conforme Tabela DENATRAN>
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_CAPTRA/1000,2))),".",""),5,"0") 	// 096 a 100: CAPACIDADE MAXIMA DE CARGA <Quantidade máxima de carga expressa em toneladas. Duas casas decimais: NNN,NN toneladas>
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_CAPCAR * 0.001,2))),".",""),5,"0") 	// 096 a 100: CAPACIDADE MAXIMA DE CARGA <Quantidade máxima de carga expressa em toneladas. Duas casas decimais: NNN,NN toneladas>
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_PESBRU/1000,2))),".",""),5,"0") 	// 101 a 105: PESO BRUTO TOTAL <Peso Bruto Total do veículo expresso em toneladas. Duas casas decimais: NNN,NN toneladas>
		//cRegVF2 += PadL(StrTran(Alltrim(STR(Round(VV2->VV2_PESBRU * 0.001,2))),".",""),5,"0") 	// 101 a 105: PESO BRUTO TOTAL <Peso Bruto Total do veículo expresso em toneladas. Duas casas decimais: NNN,NN toneladas>

		cRegVF2 := ""
		cRegVF2 += "VF2"										// 001 a 003: IDENTIFICAÇÃO DO REGISTRO <VF2>
		cRegVF2 += PadL(StrTran(Alltrim(Transform(VV2->VV2_CAPTRA * 0.001, "@E 999.99")), ",", "" ), 5, "0")
		cRegVF2 += PadR(VV1->VV1_NUMCMO,21)						// 009 a 029: NÚMERO DA CARROCERIA/CABINE <Número gravado na Caixa de Carroceria ou Cabine do Veículo.>

		If !Empty(VV2->VV2_TIPVEI)  .And. AllTrim(VV2->VV2_TIPVEI) $ _cTpVeiculo 
			cRegVF2 += _cTipoCarroc 								// 030 a 032: CÃDIGO DO TIPO DE CARROCERIA <CÃ³digo de tipo de Carroceria conforme Tabela DENATRAN>
		Else 
			cRegVF2 += PadR(VV2->VV2_CARREN,03) 								// 030 a 032: CÃDIGO DO TIPO DE CARROCERIA <CÃ³digo de tipo de Carroceria conforme Tabela DENATRAN>
		Endif
		
		cRegVF2 += PadR(VV1->VV1_CAMBIO,21)						// 033 a 053: NÚMERO DA CAIXA DE CAMBIO <Número gravado na Caixa de Câmbio do veículo>
		cRegVF2 += PadR(VV1->VV1_NUMDIF,21)						// 054 a 074: NÚMERO DO EIXO TRASEIRO/DIFERENCIAL <Número gravado no Eixo Traseiro/Diferencial do veículo>
		cRegVF2 += PadR(VV1->VV1_3EIXO,21)						// 075 a 095: NÚMERO DO TERCEIRO EIXO <Número gravado no Terceiro Eixo do veículo>
		cRegVF2 += PadL(StrTran(Alltrim(Transform(VV2->VV2_CAPCAR * 0.001, "@E 999.99")), ",", "" ), 5, "0")
		cRegVF2 += PadL(StrTran(Alltrim(Transform(VV2->VV2_PESBRU * 0.001, "@E 999.99")), ",", "" ), 5, "0")
		cRegVF2 += StrZero(VV2->VV2_QTDEIX,02) 					// 106 a 107: NÃMERO DE EIXOS <Quantidade de Eixos do veÃ­culo>
		cRegVF2 += StrZero(VV2->VV2_QTDPAS,03) 					// 108 a 110: CAPACIDADE MÃXIMA DE LOTAÃÃO <Quantidade mÃ¡xima permitida de passageiros sentados>
		cRegVF2 += Space(43)									// 111 a 153: ESPAÃO (FILLER) <Brancos>
		cRegVF2 += cEnter
		nContReg += 1
		FWrite(nHandle, cRegVF2 )
	
		//If SZ4->( DbSeek( xFilial("SZ4") + aRegs[nXi][02] ) )
		If 	aRegs[nXi,05] > 0
			SZ4->( DbGoto(aRegs[nXi,05]) )
			RecLock("SZ4", .F.)
			SZ4->Z4_ANOLOTE 	:= cValToChar( Year(dDataBase) )
			SZ4->Z4_LOTE 		:= cNumLot
			SZ4->Z4_ARQENV 		:= cArqName
			SZ4->Z4_DTAENV 		:= dDataBase
			SZ4->Z4_MARKBR 		:= "  "
			SZ4->(MsUnLock())
		EndIf
	
	Next nXi
	
	// FTP - RODAPE DO ARQUIVO (COM O TOTAL DE REGISTROS)
	If nContReg > 1
		nContReg += 1
		cRegFTP := ""

		cRegFTP += "FTP"										// 001 a 003: IDENTIFICAÇÃO DO REGISTRO <FTP>
		cRegFTP += cNumLot										// 004 a 008: NÚMERO DO LOTE <Número do Lote conforme informado no registro de Identificação>
		cRegFTP += StrZero(nContReg,9)							// 009 a 017: QUANTIDADE DE REGISTROS <Somatório dos Registros tipo ITP + VF1 + VF2 + FTP >
		cRegFTP += SPACE(136)									// 018 a 153: ESPAÇO (FILLER) <Brancos>

		FWrite(nHandle, cRegFTP )
		lRet := FClose(nHandle)
		If lRet
			ConfirmSX8()
		EndIf
	Else
		lRet := FClose(nHandle)
		RollbackSx8()
		lRet := .F.
	EndIf

	/*
	DbSelectArea("SZ4")
	SZ4->(DbCloseArea())
	DbSelectArea("VVA")
	VVA->(DbCloseArea())
	DbSelectArea("VV0")
	VV0->(DbCloseArea())
	DbSelectArea("VV1")
	VV1->(DbCloseArea())
	DbSelectArea("VV2")
	VV2->(DbCloseArea())
	DbSelectArea("VVC")
	VVC->(DbCloseArea())
	DbSelectArea("VVE")
	VVE->(DbCloseArea())
	DbSelectArea("VE1")
	VE1->(DbCloseArea())
	DbSelectArea("SA1")
	SA1->(DbCloseArea())
	DbSelectArea("SA2")
	SA2->(DbCloseArea())
	*/
	RestArea(aArea)
Return lRet




/*/{Protheus.doc} ZJSTABDIIni
Retorna NUM_DI 
@author 	DAC
@since 		25/06/2026
@version 	undefined
@param 		
@type 		function
@project 	AP667 -  Altera��o regra NUM_DI no SERPRO
@ Obs		
/*/
Static Function ZLocDIEqui(_cChave, _cDINum )
Local _cAliasPesq  	:= GetNextAlias()									As CharacTer
Local _cRet 		:= ""												As CharacTer
Local _cQuery       := ""

	//BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
	_cQuery += CRLF + " 	WITH BASE AS "
	_cQuery += CRLF + "			(    SELECT "
    _cQuery += CRLF + "    				SW6.W6_DI_NUM, "
    _cQuery += CRLF + "    				SW6.W6_HAWB, "
    _cQuery += CRLF + "    				SUBSTR(SW6.W6_DI_NUM,1,2) || SUBSTR(REPLACE(SW6.W6_DI_NUM,'BR',''),6,7) AS DI_BASE "
	_cQuery += CRLF + "    			FROM " + RetSqlName("SW6") + " SW6 " 
	_cQuery += CRLF + "    			WHERE SW6.D_E_L_E_T_ = ' ' " 
    _cQuery += CRLF + "  				AND SW6.W6_FILIAL   	= '" + xFilial("SW6") + "' "
    _cQuery += CRLF + "  				AND SW6.W6_DI_NUM 		= '" + _cDINum + "' "
    _cQuery += CRLF + "  				AND SW6.W6_HAWB NOT IN  '000000000012100' "
	_cQuery += CRLF + "		)"
	_cQuery += CRLF + "		SELECT "
    _cQuery += CRLF + "  		W6_DI_NUM, "
    _cQuery += CRLF + "  		W6_HAWB, "
    _cQuery += CRLF + "  		DI_BASE || "
    _cQuery += CRLF + "  				CASE "
    _cQuery += CRLF + "       		WHEN MOD( "
    _cQuery += CRLF + "            			  	TO_NUMBER(SUBSTR('2'||DI_BASE,1,1))*3 + "   
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,2,1))*2 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,3,1))*9 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,4,1))*8 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,5,1))*7 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,6,1))*6 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,7,1))*5 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,8,1))*4 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,9,1))*3 + "
    _cQuery += CRLF + "                			TO_NUMBER(SUBSTR('2'||DI_BASE,10,1))*2  "
    _cQuery += CRLF + "               			,11 "
    _cQuery += CRLF + "							) IN (0,1) "
    _cQuery += CRLF + "        		THEN '0' "
    _cQuery += CRLF + "        		ELSE TO_CHAR( "
    _cQuery += CRLF + "               				11 - "
    _cQuery += CRLF + "               				MOD( "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,1,1))*3 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,2,1))*2 + "
    _cQuery += CRLF + "                  				TO_NUMBER(SUBSTR('2'||DI_BASE,3,1))*9 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,4,1))*8 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,5,1))*7 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,6,1))*6 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,7,1))*5 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,8,1))*4 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,9,1))*3 + "
    _cQuery += CRLF + "                   				TO_NUMBER(SUBSTR('2'||DI_BASE,10,1))*2  "
    _cQuery += CRLF + "               					,11) "
    _cQuery += CRLF + "             				) "
    _cQuery += CRLF + "   				END AS DI_EQUIVALENTE "
	_cQuery += CRLF + "	FROM BASE "
	//EndSql

tcQuery _cQuery new Alias (_cAliasPesq)

(_cAliasPesq)->(DbGoTop())
//While (_cAliasPesq)->(!Eof())
If (_cAliasPesq)->(!Eof()) 
	_cRet := (_cAliasPesq)->DI_EQUIVALENTE
Endif 

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _cRet



/*
Select original Walisson 
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor�rio 
		WITH BASE AS
			(    SELECT
        				SW6.W6_DI_NUM,
        				SW6.W6_HAWB,
        				SUBSTR(SW6.W6_DI_NUM,1,2) || SUBSTR(REPLACE(SW6.W6_DI_NUM,'BR',''),6,7) AS DI_BASE
    			FROM %Table:SW6% SW6 
    			WHERE SW6.%notDel% 
      				AND SW6.W6_FILIAL   	= %xFilial:SW6%
      				AND SW6.W6_DI_NUM 		= %Exp:_cDINum%
      				AND SW6.W6_HAWB NOT IN  '000000000012100'
			),
			SD1 AS 
			( 	SELECT DISTINCT  SD1.D1_CONHEC
								,SD1.D1_CHASSI 
				FROM  %Table:SD1% SD1 
 				WHERE 	SW6.%notDel% 
					AND SD1.D1_FILIAL 	= %xFilial:SW6% 
					AND SD1.D1_TES 		= %Exp:_cTES%  
					AND SD1.D1_DTDIGIT >= %Exp:_cDtDig% 
					AND SD1.D1_CHASSI NOT IN (' ')
			)
		SELECT
       		W6_DI_NUM,
       		W6_HAWB,
       		D1_CHASSI,
       		DI_BASE ||
       				CASE
            		WHEN MOD(
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,1,1))*3 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,2,1))*2 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,3,1))*9 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,4,1))*8 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,5,1))*7 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,6,1))*6 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,7,1))*5 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,8,1))*4 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,9,1))*3 +
                 			  	TO_NUMBER(SUBSTR('2'||DI_BASE,10,1))*2
                 				,11
							) IN (0,1)
            		THEN '0'
            		ELSE TO_CHAR(
                   				11 -
                   				MOD(
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,1,1))*3 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,2,1))*2 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,3,1))*9 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,4,1))*8 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,5,1))*7 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,6,1))*6 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,7,1))*5 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,8,1))*4 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,9,1))*3 +
                       				TO_NUMBER(SUBSTR('2'||DI_BASE,10,1))*2
                   					,11)
                 				)
       				END AS DI_EQUIVALENTE
       	--LENGTH (W6_DI_NUM)
		FROM 	BASE
				,SD1 
		WHERE BASE.W6_HAWB = SD1.D1_CONHEC 

*/



/*/{Protheus.doc} ZPECF008
Responsavel por criar um Json de Retorno com dados do cliente 
@author 	DAC-Denilso
@since 		27/10/2026
@version 	undefined
@param 		 
@project    GAP775 - Ajuste na gera��o do arquivo SERPRO na aba Desenvolvimento
@obs 
@history    
/*/
Static Function ZPrcCliente(_cCliCod, _cCliLoja)
Local _oJson    	:= JsonObject():New()
Local _cAliasPesq  	:= GetNextAlias()

Default cCliente := ""
Default cFornece := ""

Begin Sequence 
	//Caso n�o esteja preenchido � erro
	If Empty(_cCliCod) 
		Break 
	Endif 
    BeginSql Alias _cAliasPesq
        SELECT 	NvL(R_E_C_N_O_,0) AS NREGSA1
        FROM 	%Table:SA1% SA1
        WHERE 	SA1.%NotDel%
			AND	SA1.A1_FILIAL = %xFilial:SA1%
        	AND SA1.A1_COD    = %Exp:_cCliCod%
        	AND SA1.A1_LOJA   = %Exp:_cCliLoja% 
    EndSql
    // Verifica se encontrou o registro base na SA1
    If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA1 == 0
		Break 
	Endif 
	//Cliente 
	SA1->(DbGoto((_cAliasPesq)->NREGSA1))
	_oJson["cgc"]     	:= SA1->A1_CGC
	_oJson["pessoa"]	:= SA1->A1_PESSOA 
	_oJson["uf"]     	:= SA1->A1_EST
End Sequence
If Select(_cAliasPesq) <> 0
    (_cAliasPesq)->(DbCloseArea())
    Ferase(_cAliasPesq + GetDBExtension())
Endif
Return _oJson



