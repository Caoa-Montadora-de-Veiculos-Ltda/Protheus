#include "protheus.ch"
#include "topconn.ch"
#include "fwbrowse.ch"
#include 'fwmvcdef.ch'  

#DEFINE CRLF chr(13) + chr(10)
/*
=====================================================================================
Programa.:              ZEICF036
Autor....:              A.Carlos
Data.....:              13/05/2026
Descricao / Objetivo:   Verificar Item bloqueado no cadastro de Produto x Fornecedor
Doc. Origem:            
Solicitante:           CAOA
Obs......:              
=====================================================================================
*/
User Function ZEICF036()
Local aSeek         := {}
Local aFieFilter    := {}
Local aParambox	    := {}
Local aRet		    := {}

private aArea       := SW1->(GetArea())
private aRotina     := MenuDef()
private aOldRot     := iif(Type("aRotina")<>"U",aRotina,{})
private cCadastro   := "Bloqueado no cadastro de Produto x Fornecedor"
private oFWLayer	:= nil
private oDadosBrw	:= nil
private oDespesBrw	:= nil
private oHistorBrw	:= nil
Private bSair       := .F.
Private oGetMemo       
Private cErroInt    := ''
private cPend       := ''
Private oDetBrow
Private aExcel      := {}
Private aExcel2     := {}
Private aErros      := {}

Private aDados	    := {}
Private aItens      := {}
Private aDetalhes   := {}
Private aButtons    := {{"Exporta Excel"   , {|| GeraExcel(1,aExcel)}, "Exporta Excel","Exporta Excel",{|| .T.}}} 
Private dDtAlt      := ctod("  /  /  ")

//Usuario = solicitante, cadastrado na tabela - DbSeek( xFilial("SZX") + cUser + UPPER(Alltrim(cRotina)) ), para não acessar
/*IF U_ZGENUSER( RetCodUsr() ,"ZEICF036" ,.T.) = .F. 
	RETURN Nil
ENDIF*/

SW1->(dbSetOrder(1))

AAdd( aParamBox,{1,"Número da SI" ,Space(tamSx3("W1_SI_NUM")[1]),"@!",,"SW1B  ",,010,.F.})

If ParamBox(aParambox, "EIC-PO"	, @aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)

    fwMsgRun(, { || Proc_Dados() }		, "EIC - PO", "Aguarde.... Selecionando registros..." )

	TRB->(dbGoTop())

	If TRB->(Eof())
		MsgAlert('Não há dados para consulta !!')
		Return
	Else
		oBrowse:= FWMarkBrowse():New()
		oBrowse:SetDescription(cCadastro) //Titulo da Janela
		oBrowse:SetAlias("TRB") //Indica o alias da tabela que será utilizada no Browse
		oBrowse:oBrowse:SetDBFFilter(.T.)
		oBrowse:oBrowse:SetUseFilter(.T.) //Habilita a utilização do filtro no Browse
		oBrowse:oBrowse:SetFixedBrowse(.T.)
		oBrowse:SetWalkThru(.F.) //Habilita a utilização da funcionalidade Walk-Thru no Browse
		oBrowse:SetAmbiente(.T.) //Habilita a utilização da funcionalidade Ambiente no Browse
		oBrowse:SetTemporary(.T.) //Indica que o Browse utiliza tabela temporária
		oBrowse:oBrowse:SetSeek(.T.,aSeek) //Habilita a utilização da pesquisa de registros no Browse
		oBrowse:oBrowse:SetFilterDefault("") //Indica o filtro padrão do Browse
		oBrowse:oBrowse:SetFieldFilter(aFieFilter)
		oBrowse:DisableDetails()

		//Adiciona uma coluna no Browse em tempo de execução
		oBrowse:SetColumns(ZEICF036T("TR_PRODUTO"  ,"Produto"   ,01 ,"@!" ,0,006,0))
		oBrowse:SetColumns(ZEICF036T("TR_CODPRF"   ,"Referencia",02 ,"@!" ,1,004,0))
		oBrowse:SetColumns(ZEICF036T("TR_FORNECE"  ,"Fornecedor",03 ,"@!" ,1,006,0))
		oBrowse:SetColumns(ZEICF036T("TR_LOJA"     ,"Loja"      ,04 ,"@!" ,1,002,0))
		oBrowse:SetColumns(ZEICF036T("TR_FABR"     ,"Fabricante",05 ,"@!" ,1,015,0))
		oBrowse:SetColumns(ZEICF036T("TR_FALOJA"   ,"LojaFabr"  ,06 ,"@!" ,1,010,0))		
		oBrowse:SetColumns(ZEICF036T("TR_STATUS"   ,"Status"    ,06 ,"@!" ,1,020,0))

		oBrowse:AddButton("Sair" , { || ZEICF036S()},,,, .F., 2 )
					
		oBrowse:Activate()
		oBrowse:oBrowse:Setfocus() //Seta o foco na grade
		
		SW1->(RestArea(aArea))

		if Type("aRotina")<>"U"
			aRotina := aOldRot
		EndIf

    EndIf

Endif

Return


**********************************************************************************************************************
Static Function Atualiza

cErroInt := aDados[oDadosBrw:nAt,12]
oGetMemo:Refresh() 

aDetalhes := aDados[oDadosBrw:nAt,12] 
oDetBrow:setArray(aDetalhes)
oDetBrow:Refresh()
oDetBrow:goTop()

Return


**********************************************************************************************************************
Static Function Proc_Dados()
Local cQuery      := ''
Local aCampos     := {}
Local cArqTrb
Local cIndice1    := ""

//Criar a tabela temporária

AAdd(aCampos,{"TR_PRODUTO"  ,"C",030,0}) 
AAdd(aCampos,{"TR_CODPRF"  	,"C",030,0}) 
AAdd(aCampos,{"TR_FORNECE"  ,"C",006,0})
AAdd(aCampos,{"TR_LOJA"     ,"C",002,0})
AAdd(aCampos,{"TR_FABR"     ,"C",010,0})
AAdd(aCampos,{"TR_FALOJA"   ,"C",006,0})
AAdd(aCampos,{"TR_STATUS"   ,"C",020,0})

//Se o alias estiver aberto, fechar para evitar erros com alias aberto
If (Select("TRB") <> 0)
	dbSelectArea("TRB")
	TRB->(dbCloseArea())
Endif

cArqTrb  := CriaTrab(aCampos,.T.)
cIndice1 := Alltrim(CriaTrab(,.F.))
cIndice1 := Left(cIndice1,5) + Right(cIndice1,2) + "A"

If File(cIndice1+OrdBagExt())
	FErase(cIndice1+OrdBagExt())
EndIf
			
dbUseArea(.T.,,cArqTrb,"TRB",Nil,.F.)
IndRegua("TRB", cIndice1, "TR_PRODUTO" ,,, "Indice Produto...")

//Fecha todos os índices da área de trabalho corrente.
dbClearIndex()

//Acrescenta uma ou mais ordens de determinado índice de ordens ativas da área de trabalho.
dbSetIndex(cIndice1+OrdBagExt())

//Geração de dados via query
aExcel := {}
cQuery := " SELECT DISTINCT A5_PRODUTO,A5_CODPRF,A5_FORNECE,A5_LOJA,A5_FABR,A5_FALOJA,A5_MSBLQL"
cQuery += " FROM "+ RetSQLname("SW1") + " W1"  
cQuery += " LEFT JOIN " + RetSQLName('SA5') + " A5 "        
cQuery += "     ON A5.A5_FORNECE  = W1.W1_FORN   "
cQuery += "     AND A5.A5_LOJA    = W1.W1_FORLOJ "
cQuery += "     AND A5.A5_FABR    = W1.W1_FABR   "
cQuery += "     AND A5.A5_FALOJA  = W1.W1_FABLOJ "
cQuery += "     AND A5.A5_PRODUTO = W1.W1_COD_I  "
cQuery += "     AND A5.D_E_L_E_T_ = ' '          "
cQuery += " WHERE W1.W1_SI_NUM = '" + MV_PAR01 + "'"
cQuery += "     AND W1.D_E_L_E_T_ = ' ' "
//cQuery += "     AND A5.A5_MSBLQL  = '1' " //Bloqueados já não pode entrar e sem bloqueio validar fabricante
cQuery += "     AND Substr(A5.A5_FILIAL,1,6)  = '" + Substr(xFilial("SW1"),1,6) + "'"

If Select("QRY_TRB1") > 0
	QRY_TRB1->(dbCloseArea())
EndIf

cQuery := ChangeQuery(cQuery)
dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"QRY_TRB1",.T.,.T.)
dbSelectArea("QRY_TRB1")

QRY_TRB1->(dbGoTop())

While QRY_TRB1->(!Eof())

    If RecLock("TRB",.t.)
		If QRY_TRB1->A5_PRODUTO == NIL
			QRY_TRB1->(DbSkip())
		    LOOP
		EndIf

		TRB->TR_PRODUTO  := QRY_TRB1->A5_PRODUTO
		TRB->TR_CODPRF   := QRY_TRB1->A5_CODPRF
		TRB->TR_FORNECE  := QRY_TRB1->A5_FORNECE
		TRB->TR_LOJA     := QRY_TRB1->A5_LOJA

		IF QRY_TRB1->A5_MSBLQL = "1" 
            TRB->TR_STATUS := '** Bloqueado **'
		Else
            TRB->TR_STATUS := ' '		
			If Empty(QRY_TRB1->A5_FABR) .AND. Empty(TRB->TR_FABR)
				TRB->TR_FABR := '** Vazio **'
			Else
				TRB->TR_FABR := QRY_TRB1->A5_FABR
			EndIF
		EndIf

		If QRY_TRB1->A5_FALOJA = '  '
	        TRB->TR_FALOJA := '** Vz **'
		Else
	    	TRB->TR_FALOJA := QRY_TRB1->A5_FALOJA
		EndIF

		TRB->(MsUnLock())
    Endif

    dbSelectArea("QRY_TRB1")
	QRY_TRB1->(dbSkip())

End

Return


***************************************************************************************************************
Static Function GeraExcel(nTipo,aPlanilha)            
Private aAuxZZ  := {}

aAuxZZ := aClone(aPlanilha) 

Gera_ArqExcel(nTipo,aPlanilha)

IF nTipo == 1
    aExcel := aClone(aAuxZZ)
ElseIF nTipo == 2
    aExcel2 := aClone(aAuxZZ)
ElseIF nTipo == 3
    aErros := aClone(aAuxZZ)
EndIF

Return


**********************************************************************************************************************************
Static Function Gera_ArqExcel(nTipo,aPlanilha)

Local aCabDados   := {}
Local oFWMsExcel 
Local nI          := 0
Local cArquivo    :='c:\temp\'

//If !ApOleClient("MSExcel")
	//MsgAlert("Microsoft Excel não instalado!")
	//Return
//EndIf         

MsgRun("Favor Aguardar.....", "Exportando os Registros para o Excel",{||DlgToExcel({ {"ARRAY", 'EIC-PO', aCabDados, aPlanilha} }) })                                          

oFWMsExcel := FWMSExcel():New()
oFWMsExcel:AddworkSheet("EIC-PO") 
oFWMsExcel:AddTable("EIC-PO","Registros")
   
For nI:= 1 To Len(aPlanilha)
	oFWMsExcel:AddRow("EIC-PO","Registros",aPlanilha[nI])
Next nI

oFWMsExcel:Activate()
oFWMsExcel:GetXMLFile(cArquivo)
oExcel := MsExcel():New()             
oExcel:WorkBooks:Open(cArquivo)     
oExcel:SetVisible(.T.)                 
oExcel:Destroy()        
       
Return()


/*
=====================================================================================
Programa.:              ZCOMF008T
Autor....:              A. Oliveira
Data.....:              27/01/2020
Descricao / Objetivo:   Função para criar as colunas do grid
Doc. Origem:            COM101 - Nota Fiscal RGLog
Solicitante:            Logistica
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZEICF036T(cCampo,cTitulo,nArrData,cPicture,nAlign,nSize,nDecimal)
Local aColumn
Local bData      := {||}
Default nAlign   := 1
Default nSize    := 20
Default nDecimal := 0
Default nArrData := 0  
        
If nArrData > 0
    bData := &("{||" + cCampo +"}")  
EndIf
    
/* Array da coluna
[n][01] Título da coluna
[n][02] Code-Block de carga dos dados
[n][03] Tipo de dados
[n][04] Máscara
[n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
[n][06] Tamanho
[n][07] Decimal
[n][08] Indica se permite a edição
[n][09] Code-Block de validação da coluna após a edição
[n][10] Indica se exibe imagem
[n][11] Code-Block de execução do duplo clique
[n][12] Variável a ser utilizada na edição (ReadVar)
[n][13] Code-Block de execução do clique no header
[n][14] Indica se a coluna está deletada
[n][15] Indica se a coluna será exibida nos detalhes do Browse
[n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
*/
aColumn := {cTitulo,bData,,cPicture,nAlign,nSize,nDecimal,.F.,{||.T.},.F.,{||.T.},NIL,{||.T.},.F.,.F.,{}}

Return {aColumn}


/*/{Protheus.doc} ZEICF036
//Definição do menu - aRotina
@author A. Carlos
@since 13/05/26
@version  
@type function
/*/
Static Function MenuDef()
Local aRotina := {}

	aAdd(aRotina,{'Sair' , 'Encerrar()' , 0 , 4 , 0 , NIL})
   
Return aRotina


/*/{Protheus.doc} ZEICF036
//Encerramento do Browse
@author A. Carlos
@since 13/05/26
@version  
@type function
/*/
Static Function ZEICF036S()

	if Type("aRotina")<>"U"
		aRotina := aOldRot
	EndIf

    CloseBrowse()

	SW1->(RestArea(aArea))

Return()
