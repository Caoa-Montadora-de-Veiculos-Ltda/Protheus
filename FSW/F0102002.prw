#include 'protheus.ch'
#include "FWMVCDEF.CH"
#include "TopConn.ch"
#include 'PrTopDef.Ch'

#Define PL Chr(13)+Chr(10)



/*/F0102002 
Tela MVC de cadastro de Layouts para os Relatórios do Funções Contas a Pagar. 
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041 
Author : Rodrigo Salomão   
Since  : 14/04/2025    
/*/
User Function F0102002() 
	Local aArea     := GetArea()
	Local cFiltro   := " ZBA_USER == '"+RetCodUsr()+"' "
	Private oBrowse := FwMBrowse():New()

	oBrowse:SetAlias('ZBA') 		  
	oBrowse:SetMenuDef('F0102002') 

	//Descrição da Parte Superior Esquerda do Browse
	oBrowse:SetDescripton("Cadastro de Layouts") 
	oBrowse:SetFilterDefault(cFiltro) //<== Adiciona o filtro no Browse
	oBrowse:Refresh() //<== Atualiza a pagina
	
	///Legenda <== Condição , Cor, Descrição    
	oBrowse:AddLegend( 'ZBA_STATUS == "1"','ENABLE'    ,'Layout Disponivel' ) 
	oBrowse:AddLegend( 'ZBA_STATUS == "2"','DISABLE'   ,'Layout Bloqueado'  ) 

	oBrowse:DisableDetails() //<== Desabilita os Detalhes da parte inferior do Browse
	
	oBrowse:Activate()       //<== Ativa o Browse 
	
	RestArea(aArea)
	
Return()

  ///////////////
 /// MENUDEF ///
///////////////
Static Function MenuDef()
	Local aRotina := {}

	//ADD OPTION aRotina TITLE 'Incluir'         ACTION 'VIEWDEF.F0102002'  OPERATION 3 ACCESS 0  
	ADD OPTION aRotina TITLE 'Incluir'         ACTION 'U_ImpLay()' 		  OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'      ACTION 'VIEWDEF.F0102002'  OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'         ACTION 'VIEWDEF.F0102002'  OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'         ACTION 'VIEWDEF.F0102002'  OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE 'Legenda'         ACTION 'eval(oBrowse:aColumns[1]:GetDoubleClick())'  OPERATION 6 ACCESS 0

Return aRotina


  //////////////// 
 /// ModelDef ///
////////////////
Static Function ModelDef()
	Local oModel    := Nil
	Local oStPai    := FWFormStruct(1,'ZBA', /*bAvalCampo*/, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)
	Local oStFilho  := FWFormStruct(1,'ZBB', /*bAvalCampo*/, /*lViewUsado*/) //Retorna a Estrutura do Alias passado como Parametro (1=Model,2=View)

	//Instancia do Objeto de Modelo de Dados
	oModel := MpFormModel():New('MDF0102002',,{|oModel| TudoOK(oModel)},)
	oModel:AddFields('PAI_F0102002', /*cOwner*/   , oStPai ,)
	oModel:AddGrid('FILHO_F0102002','PAI_F0102002',oStFilho,{|oModel,nLine,cAction,cField,xValue,xOldValue|VldGrid(oModel,nLine,cAction,cField,xValue,xOldValue)})

	///Configurar Relação das Tabelas
	oModel:SetRelation('FILHO_F0102002',{{'ZBB_FILIAL', 'ZBA_FILIAL'},{'ZBB_COD', 'ZBA_COD'}})

	///Define a chave primaria
	oModel:SetPrimaryKey({})

	//Setando as descrições
	oModel:SetDescription("Cadastro de Layout")
	oModel:GetModel('PAI_F0102002'):SetDescription('Dados do Layout')
	oModel:GetModel('FILHO_F0102002'):SetDescription('Campos do Layout')

	oModel:SetActivate(  {|oModel| SetPreValue(oModel)})
	oModel:SetVldActive( {|oModel| fAlterar(oModel)   })

Return(oModel)

  ////////////////
 /// ViewDef  ///
////////////////
Static Function ViewDef()
	Local oView         := Nil
	Local oModel        := FWLoadModel('F0102002')
	Local oStPai        := FWFormStruct(2, 'ZBA')
	Local oStFilho      := FWFormStruct(2, 'ZBB')

	//Criando a View
	oView := FWFormView():New()
	oView :SetModel(oModel)

	oStPai  :RemoveField("ZBA_FILIAL")
	oStFilho:RemoveField("ZBB_FILIAL")
	oStFilho:RemoveField("ZBB_COD"   )

	//Adicionando os campos do cabeçalho e o grid dos filhos
	oView:AddField('VIEW_PAI' ,oStPai   ,'PAI_F0102002'  )
	oView:AddGrid('VIEW_FILHO',oStFilho ,'FILHO_F0102002')

	//Setando o dimensionamento de tamanho
	oView:CreateHorizontalBox('CABEC',30)
	oView:CreateHorizontalBox('GRID' ,70)

	//Amarrando a view com as box
	oView:SetOwnerView('VIEW_PAI'  ,'CABEC')
	oView:SetOwnerView('VIEW_FILHO','GRID' )

	oView:EnableTitleView('VIEW_PAI'  ,'Cabeçalho')
	oView:EnableTitleView('VIEW_FILHO','Campos'   )

	//Habilitando título
	oView:SetCloseOnOk({ || .T. })

Return oView

  ////////////////
 /// TudoOK   ///
////////////////
Static Function TudoOK(oModel)
	Local   nOpc        := oModel:GetOperation()
	Local   lRetFin     := .T.

	Private lMsErroAuto := .F.

	If nOpc == 3  .Or. nOpc == 4 //Se for inclusão ou alteração, valida dados  
		lRetFin := VldDados(oModel)
	EndIf

Return lRetFin

  ////////////////  
 /// fAlterar ///   
////////////////
Static Function fAlterar( oModel )
	Local lRet       := .T.
	Local aArea      := GetArea()
	Public nOpere    := oModel:GetOperation()

	RestArea(aArea)

Return lRet

  /////////////////
 /// VldDados  ///
/////////////////
Static Function VldDados(oModel)
	Local lRet       := .T.
	Local oModelZBA  := oModel:GetModel('PAI_F0102002')
	Local cHelp 	 := ""

	ZBA->(DbSetOrder(2))
	if ZBA->(DbSeek( xFilial("ZBA") + RetCodUsr() ))
		While ( ZBA->ZBA_FILIAL == xFilial("ZBA") ) .And. ( ZBA->ZBA_USER == RetCodUsr() )

			///Se tentar Salvar Layout com mesmo nome que outro já existente
			if (ZBA->ZBA_DESCR == oModelZBA:GetValue("ZBA_DESCR"))
				cHelp := "Você já cadastrou outro Layout com a mesma descrição."
				Help(,, "Atenção",, cHelp, 1, 0,,,,,,{"Favor altere a descrição, antes de Salvar."})
				lRet := .F.
			Endif
			ZBA->(DbSkip())
		EndDo
	Endif

Return lRet

/*/ZBANUM
Função que controla numeração da tabela ZBA
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025   
/*/
User Function ZBANUM()
	Local cZBANum := '' //Número do Titulo
	Local cQryZBA := ""

	///Se a tabela estiver aberta, fecha tabela
	if Select('QRYZBA') > 0 
		QRYZBA->(DBclosearea())
	Endif

	cQryZBA := " SELECT MAX(ZBA_COD) AS COD "
	cQryZBA += " FROM " + RetSQLTab('ZBA')
	cQryZBA += " WHERE D_E_L_E_T_ <> '*' "
	cQryZBA := ChangeQuery(cQryZBA)

	TcQuery cQryZBA New Alias "QRYZBA"
	
	if QRYZBA->(!EOF())
		cZBANum := SOMA1(QRYZBA->COD)
	Else
		cZBANum := StrZero(1,6,0)
	Endif

Return cZBANum



/*/SetPreValue
Função que coloca previamente os valores fixados
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function SetPreValue(oModel)
	
	Local aArea        := GetArea()
	Local lRet         := .T.
	Local nOperation   := oModel:GetOperation()
	Local cZBANum	   := oModel:GetModel('PAI_F0102002'):GetValue("ZBA_COD")
	Local aCabec 	   := {}
	Local nCampo 	   := 0 
	Local cArquivo     := AllTrim(MV_PAR01)
	Local cCampo       := ""
	Local cTitulo      := ""
	Local oFile

	//Se for Inclusão
		If nOperation == 3 

			//Valida numeração do Novo Pedido de Venda
				ZBA->(DbSetOrder(1))
				While (ZBA->(DbSeek(xFilial('ZBA') + cZBANum )))
					
					//Gerando o Próximo Número 
					cZBANum := GetSXENum("ZBA","ZBA_COD")
					ConfirmSX8()
				EndDo

			///Dados Cabeçalho
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_FILIAL" , xFilial("ZBA")   )
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_COD"    , cZBANum   		  )
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_ARQUIV" , cArquivo  		  )
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_DESCR"  , SepName(cArquivo))
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_STATUS" , "1"              )
				oModel:GetModel('PAI_F0102002'):LoadValue("ZBA_USER"   , RetCodUsr()      )

			///Carrega Campos do Layout
				oFile := FWFileReader():New( cArquivo )

				if oFile:Open()

					///Recebe cabeçalho
					aCabec := Separa(oFile:GetLine(),";",.T.) 

					///Se tiver cabeçalho 
					if Len(aCabec) > 0

						///Valida Campo a Campo
						For nCampo := 1 To Len(aCabec)

							///Puxa os Dados da SX3  
								cCampo  := GetSX3Cache(AllTrim(aCabec[nCampo]), "X3_CAMPO" )
								cTitulo := GetSX3Cache(AllTrim(aCabec[nCampo]), "X3_TITULO")

							///Adiciona Campo no Layout
								oModel:GetModel('FILHO_F0102002'):AddLine()  					  		  //<== Adiciona Linha
								oModel:GetModel("FILHO_F0102002"):LoadValue("ZBB_FILIAL",xFilial("ZBB")	) //<== Filial
								oModel:GetModel("FILHO_F0102002"):LoadValue("ZBB_COD"   ,cZBANum		) //<== Codigo Layout
								oModel:GetModel("FILHO_F0102002"):LoadValue("ZBB_CAMPO" ,cCampo     	) //<== Nome do Campo
								oModel:GetModel("FILHO_F0102002"):LoadValue("ZBB_DESCR" ,cTitulo    	) //<== Descrição Campo
						Next nCampo

						///Impede que o usuario crie novas linhas
						oModel:GetModel('FILHO_F0102002'):SetNoInsertLine(.T.)
					Endif
				
				///Se Arquivo não abrir
				Else
					MsgAlert("Erro ao tentar abrir o arquivo.","Atenção")
					lRet := .F.
				Endif
		Endif
	
	//Se for Alteração
	if nOperation == 4
		///Impede que o usuario crie novas linhas
		oModel:GetModel('FILHO_F0102002'):SetNoInsertLine(.T.)
	Endif
	
	//Se for Exclusão
	if nOperation == 5
		///Impede que o usuario crie novas linhas
		oModel:GetModel('FILHO_F0102002'):SetNoInsertLine(.T.)
	EndIf	
	
	RestArea(aArea)

Return lRet



/*/
Função que Separa o Nome do Arquivo
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 14/04/2025
/*/
Static Function SepName(cName)
    Local nI   := 0
    Local nPos := 0
    Local cArq := ""

    For nI := 1 To Len(AllTrim(cName))
        if SubStr(AllTrim(cName),nI,1) == "\"
            nPos := nI
        Endif
    Next nI

    cArq := SubStr(cName,nPos+1,At(".",cName)-(nPos+1))

Return cArq



/*/
Função que Valida as ações do Grid
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041
Author : Rodrigo Salomão  
Since  : 22/05/2025
/*/
Static Function VldGrid(oModel, nLine, cAction, cField, xValue, xOldValue)
	
	Local lRet  := .T.
	Local cHelp := ""

	Do Case

		CASE cAction == 'CANSETVALUE'
			lRet  := .F.

		CASE cAction == 'SETVALUE'
			lRet  := .F.	

		CASE cAction == 'DELETE'
			cHelp := "Não é possivel deletar campos do Layout."
			Help(,, "Atenção",, cHelp, 1, 0,,,,,,{"Favor altere o Excel e inclua um Novo Layout."})
			lRet  := .F.

		CASE cAction == 'UNDELETE'

	End Case

Return lRet
